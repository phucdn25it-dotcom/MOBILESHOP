use argon2::{
    password_hash::{rand_core::OsRng, PasswordHash, PasswordHasher, PasswordVerifier, SaltString},
    Argon2,
};
use axum::{
    extract::{Query, State},
    http::{HeaderMap, StatusCode},
    response::{IntoResponse, Response},
    routing::{get, post},
    Json, Router,
};
use chrono::{Duration, Utc};
use rand_core::RngCore;
use serde::{Deserialize, Serialize};
use serde_json::{json, Value};
use sha2::{Digest, Sha256};
use sqlx::{mysql::MySqlPoolOptions, MySql, MySqlPool, Row, Transaction};
use std::{env, net::SocketAddr};
use tower_http::trace::TraceLayer;
use uuid::Uuid;

#[derive(Clone)]
struct App {
    db: MySqlPool,
}
#[derive(Serialize)]
struct ApiError {
    error: ErrorBody,
}
#[derive(Serialize)]
struct ErrorBody {
    code: &'static str,
    message: String,
}
#[derive(Debug)]
struct AppErr(StatusCode, &'static str, String);
impl IntoResponse for AppErr {
    fn into_response(self) -> Response {
        (
            self.0,
            Json(ApiError {
                error: ErrorBody {
                    code: self.1,
                    message: self.2,
                },
            }),
        )
            .into_response()
    }
}
type Result<T> = std::result::Result<T, AppErr>;
fn bad(message: impl Into<String>) -> AppErr {
    AppErr(StatusCode::BAD_REQUEST, "invalid_request", message.into())
}
fn internal<E: std::fmt::Display>(e: E) -> AppErr {
    eprintln!("Rust API database/crypto error: {e}");
    AppErr(
        StatusCode::INTERNAL_SERVER_ERROR,
        "internal_error",
        "Lỗi xử lý phía máy chủ.".into(),
    )
}
fn unavailable() -> AppErr {
    AppErr(
        StatusCode::UNAUTHORIZED,
        "unauthorized",
        "Phiên đăng nhập không hợp lệ hoặc đã hết hạn.".into(),
    )
}
fn sha(value: &str) -> String {
    format!("{:x}", Sha256::digest(value.as_bytes()))
}

fn qr_expiry_minutes() -> i64 {
    env::var("SHOP_QR_EXPIRY_MINUTES")
        .ok()
        .and_then(|value| value.parse::<i64>().ok())
        .unwrap_or(5)
        .clamp(1, 30)
}

fn qr_account_config() -> Option<(String, String, String, String)> {
    let bank_bin = env::var("SHOP_QR_BANK_BIN").ok()?;
    let bank_name = env::var("SHOP_QR_BANK_NAME").ok()?;
    let account = env::var("SHOP_QR_ACCOUNT").ok()?;
    let account_name = env::var("SHOP_QR_ACCOUNT_NAME").ok()?;
    if bank_bin.len() != 6
        || !bank_bin.bytes().all(|byte| byte.is_ascii_digit())
        || !(6..=20).contains(&account.len())
        || !account.bytes().all(|byte| byte.is_ascii_digit())
        || bank_name.trim().is_empty()
        || account_name.trim().is_empty()
    {
        return None;
    }
    Some((bank_bin, bank_name, account, account_name))
}

fn emv_tag(id: &str, value: &str) -> String {
    format!("{id}{:02}{value}", value.as_bytes().len())
}

fn crc16_ccitt_false(value: &str) -> u16 {
    let mut crc = 0xffff_u16;
    for byte in value.as_bytes() {
        crc ^= (*byte as u16) << 8;
        for _ in 0..8 {
            crc = if crc & 0x8000 != 0 {
                (crc << 1) ^ 0x1021
            } else {
                crc << 1
            };
        }
    }
    crc
}

fn url_component(value: &str) -> String {
    let mut encoded = String::new();
    for byte in value.bytes() {
        if byte.is_ascii_alphanumeric() || matches!(byte, b'-' | b'_' | b'.' | b'~') {
            encoded.push(byte as char);
        } else {
            encoded.push_str(&format!("%{byte:02X}"));
        }
    }
    encoded
}

fn viet_qr_details(
    number: &str,
    amount: i64,
    expires_at: &str,
    expires_in_seconds: i64,
) -> Option<Value> {
    let (bank_bin, bank_name, account, account_name) = qr_account_config()?;
    if amount <= 0 {
        return None;
    }
    let beneficiary = emv_tag("00", &bank_bin) + &emv_tag("01", &account);
    let merchant = emv_tag("00", "A000000727")
        + &emv_tag("01", &beneficiary)
        + &emv_tag("02", "QRIBFTTA");
    let additional = emv_tag("08", number);
    let mut payload = emv_tag("00", "01")
        + &emv_tag("01", "12")
        + &emv_tag("38", &merchant)
        + &emv_tag("53", "704")
        + &emv_tag("54", &amount.to_string())
        + &emv_tag("58", "VN")
        + &emv_tag("62", &additional)
        + "6304";
    let checksum = crc16_ccitt_false(&payload);
    payload.push_str(&format!("{checksum:04X}"));
    let image_url = format!(
        "https://img.vietqr.io/image/{bank_bin}-{account}-compact2.png?amount={amount}&addInfo={}&accountName={}",
        url_component(number),
        url_component(&account_name),
    );

    Some(json!({
        "bank": bank_name,
        "account": account,
        "recipient": account_name,
        "amount": amount,
        "reference": number,
        "expires_at": expires_at,
        "expires_in_seconds": expires_in_seconds.max(0),
        "qr_payload": payload,
        "qr_image_url": image_url,
    }))
}

async fn enqueue_mail_tx(
    tx: &mut Transaction<'_, MySql>,
    recipient: Option<&str>,
    dedupe_key: &str,
    payload: Value,
) -> Result<()> {
    let Some(recipient) = recipient.map(str::trim).filter(|value| !value.is_empty()) else {
        return Ok(());
    };
    let payload = serde_json::to_string(&payload).map_err(internal)?;
    sqlx::query("INSERT IGNORE INTO mail_outbox(recipient,dedupe_key,payload,attempts,next_attempt_at,created_at,updated_at) VALUES(?,?,?,0,NOW(),NOW(),NOW())")
        .bind(recipient)
        .bind(dedupe_key)
        .bind(payload)
        .execute(&mut **tx)
        .await
        .map_err(internal)?;
    Ok(())
}

#[derive(Deserialize)]
struct ProductQuery {
    q: Option<String>,
    brand: Option<String>,
    min_price: Option<i64>,
    max_price: Option<i64>,
    ram: Option<String>,
    storage: Option<String>,
    in_stock: Option<bool>,
    sort: Option<String>,
    page: Option<u32>,
}
#[derive(Deserialize)]
struct PromotionCheck {
    code: String,
    subtotal: i64,
}
async fn products(State(s): State<App>, Query(q): Query<ProductQuery>) -> Result<Json<Value>> {
    let mut sql=String::from("SELECT p.id,p.sku,p.name,p.slug,p.description,p.image_url,p.price,p.ram,p.storage,p.screen,p.cpu,p.battery,b.name brand,CAST(COALESCE((SELECT SUM(i.on_hand-i.reserved) FROM product_variants v JOIN inventories i ON i.variant_id=v.id WHERE v.product_id=p.id AND v.is_active=1),0) AS SIGNED) stock FROM products p JOIN brands b ON b.id=p.brand_id WHERE p.is_active=1 AND p.deleted_at IS NULL");
    if q.q.is_some() {
        sql.push_str(" AND (p.name LIKE ? OR p.sku LIKE ?)")
    };
    if q.brand.is_some() {
        sql.push_str(" AND b.name=?")
    };
    if q.min_price.is_some() {
        sql.push_str(" AND p.price>=?")
    };
    if q.max_price.is_some() {
        sql.push_str(" AND p.price<=?")
    };
    if q.ram.is_some() {
        sql.push_str(" AND p.ram=?")
    };
    if q.storage.is_some() {
        sql.push_str(" AND p.storage=?")
    };
    if q.in_stock.unwrap_or(false) {
        sql.push_str(" AND EXISTS(SELECT 1 FROM product_variants vi JOIN inventories ii ON ii.variant_id=vi.id WHERE vi.product_id=p.id AND vi.is_active=1 AND ii.on_hand>ii.reserved)")
    };
    match q.sort.as_deref() {
        Some("price_asc") => sql.push_str(" ORDER BY p.price ASC"),
        Some("price_desc") => sql.push_str(" ORDER BY p.price DESC"),
        _ => sql.push_str(" ORDER BY p.id"),
    };
    sql.push_str(" LIMIT 48 OFFSET ?");
    let mut query = sqlx::query(&sql);
    if let Some(x) = q.q.as_ref() {
        let like = format!("%{}%", x);
        query = query.bind(like.clone()).bind(like)
    };
    if let Some(x) = q.brand {
        query = query.bind(x)
    };
    if let Some(x) = q.min_price {
        query = query.bind(x)
    };
    if let Some(x) = q.max_price {
        query = query.bind(x)
    };
    if let Some(x) = q.ram {
        query = query.bind(x)
    };
    if let Some(x) = q.storage {
        query = query.bind(x)
    };
    query = query.bind(q.page.unwrap_or(1).saturating_sub(1) * 48);
    let rows = query.fetch_all(&s.db).await.map_err(internal)?;
    let ids: Vec<u64> = rows.iter().map(|r| r.get("id")).collect();
    let mut variants = std::collections::HashMap::<u64, Vec<Value>>::new();
    if !ids.is_empty() {
        let marks = vec!["?"; ids.len()].join(",");
        let qv_sql = format!("SELECT v.id,v.product_id,v.sku,v.color,v.storage,v.price,i.on_hand-i.reserved stock FROM product_variants v JOIN inventories i ON i.variant_id=v.id WHERE v.product_id IN ({marks}) AND v.is_active=1 ORDER BY v.id");
        let mut qv = sqlx::query(&qv_sql);
        for id in ids {
            qv = qv.bind(id)
        }
        let vs = qv.fetch_all(&s.db).await.map_err(internal)?;
        for v in vs {
            let id: u64 = v.get("product_id");
            variants.entry(id).or_default().push(json!({"id":v.get::<u64,_>("id"),"sku":v.get::<String,_>("sku"),"color":v.get::<String,_>("color"),"storage":v.get::<String,_>("storage"),"price":v.get::<i64,_>("price"),"stock":v.get::<i32,_>("stock")}));
        }
    }
    let data:Vec<Value>=rows.into_iter().map(|r|{let id:u64=r.get("id");json!({"id":id,"sku":r.get::<String,_>("sku"),"name":r.get::<String,_>("name"),"slug":r.get::<String,_>("slug"),"description":r.get::<Option<String>,_>("description"),"image":r.get::<Option<String>,_>("image_url"),"price":r.get::<i64,_>("price"),"ram":r.get::<Option<String>,_>("ram"),"storage":r.get::<Option<String>,_>("storage"),"screen":r.get::<Option<String>,_>("screen"),"cpu":r.get::<Option<String>,_>("cpu"),"battery":r.get::<Option<String>,_>("battery"),"brand":r.get::<String,_>("brand"),"stock":r.get::<i64,_>("stock"),"variants":variants.remove(&id).unwrap_or_default()})}).collect();
    Ok(Json(
        json!({"data":data,"page":q.page.unwrap_or(1),"per_page":48}),
    ))
}

async fn validate_promotion(
    State(s): State<App>,
    Query(q): Query<PromotionCheck>,
) -> Result<Json<Value>> {
    let code = q.code.trim().to_uppercase();
    if code.is_empty() || code.len() > 40 || q.subtotal < 0 {
        return Err(bad("Mã giảm giá hoặc giá trị đơn hàng không hợp lệ."));
    }
    let promotion = sqlx::query("SELECT percent_off,min_subtotal FROM promotions WHERE code=? AND is_active=1 AND (starts_at IS NULL OR starts_at<=NOW()) AND (ends_at IS NULL OR ends_at>=NOW())")
        .bind(&code)
        .fetch_optional(&s.db)
        .await
        .map_err(internal)?
        .ok_or_else(|| bad("Mã giảm giá không hợp lệ hoặc đã hết hạn."))?;
    let minimum: i64 = promotion.get("min_subtotal");
    if q.subtotal < minimum {
        return Err(bad(format!(
            "Đơn hàng cần đạt tối thiểu {} đ để dùng mã này.",
            minimum
        )));
    }
    let percent: i64 = promotion.get::<u8, _>("percent_off") as i64;
    let discount = q
        .subtotal
        .checked_mul(percent)
        .ok_or_else(|| bad("Giá trị giảm vượt giới hạn."))?
        / 100;
    Ok(Json(
        json!({"data":{"code":code,"percent_off":percent,"min_subtotal":minimum,"discount":discount}}),
    ))
}

#[derive(Deserialize)]
struct Register {
    name: String,
    email: String,
    phone: String,
    password: String,
}
#[derive(Deserialize)]
struct Login {
    identity: String,
    password: String,
}
#[derive(Deserialize)]
struct PasswordResetRequest {
    email: String,
}
#[derive(Deserialize)]
struct PasswordResetConfirm {
    email: String,
    otp: String,
    password: String,
}
#[derive(Serialize)]
struct AuthReply {
    token: String,
    user: Value,
}
async fn new_session(db: &MySqlPool, user_id: u64) -> Result<AuthReply> {
    let token = Uuid::new_v4().to_string() + &Uuid::new_v4().to_string();
    sqlx::query("INSERT INTO auth_sessions(user_id,token_hash,expires_at,created_at,updated_at) VALUES(?,?,?,NOW(),NOW())").bind(user_id).bind(sha(&token)).bind(Utc::now().naive_utc()+Duration::days(14)).execute(db).await.map_err(internal)?;
    let user = sqlx::query("SELECT u.id,u.name,u.email FROM users u WHERE u.id=?")
        .bind(user_id)
        .fetch_one(db)
        .await
        .map_err(internal)?;
    let role = current_role(db, user_id)
        .await?
        .unwrap_or_else(|| "customer".into());
    let permissions = permission_names(db, user_id).await?;
    Ok(AuthReply {
        token,
        user: json!({"id":user.get::<u64,_>("id"),"name":user.get::<String,_>("name"),"email":user.get::<String,_>("email"),"role":role,"permissions":permissions}),
    })
}
async fn register(
    State(s): State<App>,
    Json(v): Json<Register>,
) -> Result<(StatusCode, Json<AuthReply>)> {
    let email = v.email.trim().to_lowercase();
    let valid_email = email.split_once('@').is_some_and(|(local, domain)| {
        !local.is_empty()
            && domain.contains('.')
            && !domain.starts_with('.')
            && !domain.ends_with('.')
            && !email.chars().any(char::is_whitespace)
    });
    if v.name.trim().is_empty()
        || !valid_email
        || email.len() > 254
        || v.password.len() < 10
        || v.phone.trim().len() < 9
    {
        return Err(bad("Thông tin đăng ký chưa hợp lệ."));
    };
    let hash = Argon2::default()
        .hash_password(v.password.as_bytes(), &SaltString::generate(&mut OsRng))
        .map_err(internal)?
        .to_string();
    let mut tx = s.db.begin().await.map_err(internal)?;
    let inserted=sqlx::query("INSERT INTO users(name,email,password,phone,is_active,created_at,updated_at) VALUES(?,?,?,?,1,NOW(),NOW())").bind(v.name.trim()).bind(&email).bind(hash).bind(v.phone.trim()).execute(&mut *tx).await.map_err(|_|AppErr(StatusCode::CONFLICT,"account_exists","Email hoặc số điện thoại đã được đăng ký.".into()))?;
    let user_id = inserted.last_insert_id();
    sqlx::query("INSERT INTO customers(user_id,created_at,updated_at) VALUES(?,NOW(),NOW())")
        .bind(user_id)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    sqlx::query(
        "INSERT INTO user_roles(user_id,role_id) SELECT ?,id FROM roles WHERE name='customer'",
    )
    .bind(user_id)
    .execute(&mut *tx)
    .await
    .map_err(internal)?;
    enqueue_mail_tx(
        &mut tx,
        Some(&email),
        &format!("account:{user_id}:welcome"),
        json!({"event":"welcome","customer_name":v.name.trim()}),
    )
    .await?;
    tx.commit().await.map_err(internal)?;
    Ok((
        StatusCode::CREATED,
        Json(new_session(&s.db, user_id).await?),
    ))
}

async fn request_password_reset(
    State(s): State<App>,
    Json(v): Json<PasswordResetRequest>,
) -> Result<Json<Value>> {
    let email = v.email.trim().to_lowercase();
    if email.len() > 254 || !email.contains('@') {
        return Err(bad("Email không hợp lệ."));
    }
    let mut tx = s.db.begin().await.map_err(internal)?;
    let user = sqlx::query("SELECT id,email FROM users WHERE LOWER(email)=? AND is_active=1 AND deleted_at IS NULL FOR UPDATE")
        .bind(&email)
        .fetch_optional(&mut *tx)
        .await
        .map_err(internal)?;

    if let Some(user) = user {
        let user_id: u64 = user.get("id");
        let recipient: String = user.get("email");
        let cooldown = sqlx::query("SELECT TIMESTAMPDIFF(SECOND,last_sent_at,NOW()) < 60 AS active FROM password_reset_otps WHERE user_id=? FOR UPDATE")
            .bind(user_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .map(|row| row.get::<bool, _>("active"))
            .unwrap_or(false);
        if !cooldown {
            let otp = format!("{:06}", OsRng.next_u32() % 1_000_000);
            let nonce = Uuid::new_v4().to_string();
            let otp_hash = Argon2::default()
                .hash_password(otp.as_bytes(), &SaltString::generate(&mut OsRng))
                .map_err(internal)?
                .to_string();
            sqlx::query("UPDATE mail_outbox SET sent_at=NOW(),claimed_at=NULL,updated_at=NOW() WHERE recipient=? AND dedupe_key LIKE ? AND sent_at IS NULL")
                .bind(&recipient)
                .bind(format!("reset:{user_id}:%"))
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            sqlx::query("INSERT INTO password_reset_otps(user_id,otp_hash,nonce,attempts,expires_at,last_sent_at,created_at,updated_at) VALUES(?,?,?,0,DATE_ADD(NOW(),INTERVAL 10 MINUTE),NOW(),NOW(),NOW()) ON DUPLICATE KEY UPDATE otp_hash=VALUES(otp_hash),nonce=VALUES(nonce),attempts=0,expires_at=VALUES(expires_at),last_sent_at=NOW(),updated_at=NOW()")
                .bind(user_id)
                .bind(otp_hash)
                .bind(&nonce)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            let payload = json!({
                "event": "password_reset",
                "otp": otp,
                "expires_in_minutes": 10,
            });
            enqueue_mail_tx(
                &mut tx,
                Some(&recipient),
                &format!("reset:{user_id}:{nonce}"),
                payload,
            )
            .await?;
        }
    }
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"message":"Nếu email thuộc tài khoản đang hoạt động, mã OTP sẽ được gửi trong ít phút."})))
}

async fn reset_password(
    State(s): State<App>,
    Json(v): Json<PasswordResetConfirm>,
) -> Result<Json<Value>> {
    let email = v.email.trim().to_lowercase();
    if email.len() > 254 || !email.contains('@') || v.otp.len() != 6 || !v.otp.bytes().all(|b| b.is_ascii_digit()) || v.password.len() < 10 {
        return Err(bad("Email, mã OTP hoặc mật khẩu chưa hợp lệ."));
    }
    let mut tx = s.db.begin().await.map_err(internal)?;
    let reset = sqlx::query("SELECT r.user_id,r.otp_hash,r.attempts,(r.expires_at>NOW()) AS active FROM password_reset_otps r JOIN users u ON u.id=r.user_id WHERE LOWER(u.email)=? AND u.is_active=1 AND u.deleted_at IS NULL FOR UPDATE")
        .bind(&email)
        .fetch_optional(&mut *tx)
        .await
        .map_err(internal)?
        .ok_or_else(|| bad("Mã OTP không hợp lệ, đã hết hạn hoặc đã được sử dụng."))?;
    let user_id: u64 = reset.get("user_id");
    let attempts: u8 = reset.get("attempts");
    let active: bool = reset.get("active");
    let stored_hash: String = reset.get("otp_hash");
    if !active || attempts >= 5 {
        sqlx::query("DELETE FROM password_reset_otps WHERE user_id=?")
            .bind(user_id)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        tx.commit().await.map_err(internal)?;
        return Err(bad("Mã OTP không hợp lệ, đã hết hạn hoặc đã được sử dụng."));
    }
    let parsed_otp_hash = PasswordHash::new(&stored_hash).map_err(internal)?;
    let matches = Argon2::default()
        .verify_password(v.otp.as_bytes(), &parsed_otp_hash)
        .is_ok();
    if !matches {
        sqlx::query("UPDATE password_reset_otps SET attempts=attempts+1,updated_at=NOW() WHERE user_id=?")
            .bind(user_id)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        tx.commit().await.map_err(internal)?;
        return Err(bad("Mã OTP không đúng."));
    }
    let password_hash = Argon2::default()
        .hash_password(v.password.as_bytes(), &SaltString::generate(&mut OsRng))
        .map_err(internal)?
        .to_string();
    sqlx::query("UPDATE users SET password=?,updated_at=NOW() WHERE id=?")
        .bind(password_hash)
        .bind(user_id)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    sqlx::query("UPDATE auth_sessions SET revoked_at=NOW(),updated_at=NOW() WHERE user_id=? AND revoked_at IS NULL")
        .bind(user_id)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    sqlx::query("DELETE FROM password_reset_otps WHERE user_id=?")
        .bind(user_id)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"ok":true,"message":"Đặt lại mật khẩu thành công. Hãy đăng nhập bằng mật khẩu mới."})))
}

async fn login(State(s): State<App>, Json(v): Json<Login>) -> Result<Json<AuthReply>> {
    let identity = v.identity.trim().to_lowercase();
    let phone: String = identity.chars().filter(|c| !c.is_whitespace()).collect();
    let row = sqlx::query(
        "SELECT id,password,is_active FROM users WHERE LOWER(email)=? OR phone=? LIMIT 1",
    )
    .bind(&identity)
    .bind(&phone)
    .fetch_optional(&s.db)
    .await
    .map_err(internal)?
    .ok_or_else(unavailable)?;
    let encoded: String = row.get("password");
    let parsed = PasswordHash::new(&encoded).map_err(internal)?;
    if !row.get::<bool, _>("is_active")
        || Argon2::default()
            .verify_password(v.password.as_bytes(), &parsed)
            .is_err()
    {
        return Err(unavailable());
    };
    Ok(Json(new_session(&s.db, row.get("id")).await?))
}
async fn logout(State(s): State<App>, headers: HeaderMap) -> Result<Json<Value>> {
    let token = bearer(&headers).ok_or_else(unavailable)?;
    sqlx::query("UPDATE auth_sessions SET revoked_at=NOW(),updated_at=NOW() WHERE token_hash=? AND revoked_at IS NULL").bind(sha(token)).execute(&s.db).await.map_err(internal)?;
    Ok(Json(json!({"ok":true})))
}
fn bearer(h: &HeaderMap) -> Option<&str> {
    h.get("authorization")?
        .to_str()
        .ok()?
        .strip_prefix("Bearer ")
}
async fn user_id(db: &MySqlPool, h: &HeaderMap) -> Result<u64> {
    let token = bearer(h).ok_or_else(unavailable)?;
    sqlx::query("SELECT s.user_id FROM auth_sessions s JOIN users u ON u.id=s.user_id WHERE s.token_hash=? AND s.revoked_at IS NULL AND s.expires_at>NOW() AND u.is_active=1 AND u.deleted_at IS NULL").bind(sha(token)).fetch_optional(db).await.map_err(internal)?.map(|r|r.get::<u64,_>("user_id")).ok_or_else(unavailable)
}
async fn current_role(db: &MySqlPool, user: u64) -> Result<Option<String>> {
    let row=sqlx::query("SELECT r.name FROM user_roles ur JOIN roles r ON r.id=ur.role_id WHERE ur.user_id=? AND r.is_active=1 ORDER BY CASE r.name WHEN 'administrator' THEN 0 WHEN 'manager' THEN 1 WHEN 'sales' THEN 2 WHEN 'warehouse' THEN 3 ELSE 9 END LIMIT 1").bind(user).fetch_optional(db).await.map_err(internal)?;
    Ok(row.map(|r| r.get("name")))
}
async fn permission_names(db: &MySqlPool, user: u64) -> Result<Vec<String>> {
    if current_role(db, user).await?.as_deref() == Some("administrator") {
        return Ok(vec!["*".into()]);
    };
    let rows=sqlx::query("SELECT DISTINCT p.name FROM permissions p JOIN role_permissions rp ON rp.permission_id=p.id JOIN user_roles ur ON ur.role_id=rp.role_id JOIN roles r ON r.id=ur.role_id WHERE ur.user_id=? AND p.is_active=1 AND r.is_active=1 ORDER BY p.name").bind(user).fetch_all(db).await.map_err(internal)?;
    Ok(rows.into_iter().map(|r| r.get("name")).collect())
}
async fn authorize(db: &MySqlPool, headers: &HeaderMap, permission: &str) -> Result<u64> {
    let user = user_id(db, headers).await?;
    let row=sqlx::query("SELECT EXISTS(SELECT 1 FROM user_roles ur JOIN roles r ON r.id=ur.role_id LEFT JOIN role_permissions rp ON rp.role_id=r.id LEFT JOIN permissions p ON p.id=rp.permission_id WHERE ur.user_id=? AND r.is_active=1 AND (r.name='administrator' OR (p.name=? AND p.is_active=1))) allowed").bind(user).bind(permission).fetch_one(db).await.map_err(internal)?;
    if !row.get::<bool, _>("allowed") {
        return Err(AppErr(
            StatusCode::FORBIDDEN,
            "forbidden",
            "Bạn không có quyền thực hiện thao tác này.".into(),
        ));
    };
    Ok(user)
}
async fn customer_id(db: &MySqlPool, headers: &HeaderMap) -> Result<u64> {
    let user = user_id(db, headers).await?;
    let role = current_role(db, user).await?;
    if role.as_deref() != Some("customer") {
        return Err(AppErr(
            StatusCode::FORBIDDEN,
            "customer_only",
            "Chức năng này chỉ dành cho khách hàng.".into(),
        ));
    };
    Ok(user)
}

#[derive(Deserialize)]
struct AdminQuery {
    q: Option<String>,
    status: Option<String>,
    page: Option<u32>,
    per_page: Option<u32>,
    sort: Option<String>,
    direction: Option<String>,
}
async fn admin_list(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path(resource): axum::extract::Path<String>,
    Query(q): Query<AdminQuery>,
) -> Result<Json<Value>> {
    let permission = match resource.as_str() {
        "products" => "products.read",
        "categories" => "categories.manage",
        "brands" => "brands.manage",
        "suppliers" => "suppliers.manage",
        "customers" => "customers.read",
        "orders" => "orders.read",
        "payments" => "payments.read",
        "inventory" | "inventory_transactions" => "inventory.read",
        "imports" => "imports.read",
        "imei" => "imei.manage",
        "promotions" => "promotions.manage",
        "warranties" => "warranties.manage",
        "returns" => "returns.manage",
        "reviews" => "reviews.moderate",
        "users" => "users.read",
        "roles" => "roles.manage",
        "permissions" => "roles.manage",
        "logs" => "logs.read",
        "settings" => "settings.manage",
        "reports" => "reports.view",
        _ => return Err(bad("Phân hệ không tồn tại.")),
    };
    authorize(&s.db, &headers, permission).await?;
    if resource == "reports" {
        return report_data(State(s), headers, Query(q)).await;
    }
    let (select,search_cols,status_col,default_sort)=match resource.as_str(){
        "products"=>("SELECT JSON_OBJECT('id',p.id,'sku',p.sku,'name',p.name,'brand',b.name,'brand_id',p.brand_id,'category',c.name,'category_id',p.category_id,'price',p.price,'cost',p.cost,'ram',p.ram,'storage',p.storage,'color',(SELECT v.color FROM product_variants v WHERE v.product_id=p.id ORDER BY v.id LIMIT 1),'stock',CAST(COALESCE((SELECT SUM(i.on_hand-i.reserved) FROM product_variants v JOIN inventories i ON i.variant_id=v.id WHERE v.product_id=p.id),0) AS SIGNED),'active',p.is_active,'image',p.image_url) item FROM products p JOIN brands b ON b.id=p.brand_id LEFT JOIN categories c ON c.id=p.category_id WHERE p.deleted_at IS NULL","p.name,p.sku,b.name","p.is_active","p.id"),
        "categories"=>("SELECT JSON_OBJECT('id',c.id,'name',c.name,'slug',c.slug,'parent_id',c.parent_id,'active',c.is_active,'products',(SELECT COUNT(*) FROM products p WHERE p.category_id=c.id AND p.deleted_at IS NULL)) item FROM categories c WHERE 1=1","c.name,c.slug","c.is_active","c.name"),
        "brands"=>("SELECT JSON_OBJECT('id',b.id,'name',b.name,'slug',b.slug,'active',b.is_active,'products',(SELECT COUNT(*) FROM products p WHERE p.brand_id=b.id AND p.deleted_at IS NULL)) item FROM brands b WHERE 1=1","b.name,b.slug","b.is_active","b.name"),
        "suppliers"=>("SELECT JSON_OBJECT('id',s.id,'name',s.name,'phone',s.phone,'email',s.email,'address',s.address,'active',s.is_active) item FROM suppliers s WHERE 1=1","s.name,s.phone,s.email","s.is_active","s.name"),
        "customers"=>("SELECT JSON_OBJECT('id',u.id,'name',u.name,'email',u.email,'phone',u.phone,'active',u.is_active,'orders',(SELECT COUNT(*) FROM orders o WHERE o.user_id=u.id)) item FROM users u JOIN customers c ON c.user_id=u.id WHERE u.deleted_at IS NULL","u.name,u.email,u.phone","u.is_active","u.name"),
        "orders"=>("SELECT JSON_OBJECT('id',o.id,'number',o.number,'customer',u.name,'recipient',o.recipient,'phone',o.phone,'shipping_address',o.shipping_address,'subtotal',o.subtotal,'discount',o.discount,'shipping_fee',o.shipping_fee,'total',o.total,'status',o.status,'payment_method',o.payment_method,'payment_status',(SELECT p.status FROM payments p WHERE p.order_id=o.id ORDER BY p.id DESC LIMIT 1),'payment_expires_at',(SELECT p.expires_at FROM payments p WHERE p.order_id=o.id ORDER BY p.id DESC LIMIT 1),'product',(SELECT CONCAT(oi.product_name,' (',oi.storage,')') FROM order_items oi WHERE oi.order_id=o.id ORDER BY oi.id LIMIT 1),'created_at',o.created_at) item FROM orders o LEFT JOIN users u ON u.id=o.user_id WHERE 1=1","o.number,o.recipient,o.phone,u.name","o.status","o.created_at"),
        "payments"=>("SELECT JSON_OBJECT('id',p.id,'order_id',o.number,'method',p.method,'status',p.status,'amount',p.amount,'reference',p.reference,'expires_at',p.expires_at,'created_at',p.created_at) item FROM payments p JOIN orders o ON o.id=p.order_id WHERE 1=1","o.number,p.reference","p.status","p.created_at"),
        "inventory"=>("SELECT JSON_OBJECT('id',i.id,'variant_id',v.id,'sku',v.sku,'product',p.name,'color',v.color,'storage',v.storage,'on_hand',i.on_hand,'reserved',i.reserved,'available',i.on_hand-i.reserved) item FROM inventories i JOIN product_variants v ON v.id=i.variant_id JOIN products p ON p.id=v.product_id WHERE p.deleted_at IS NULL","p.name,v.sku,v.color","","p.name"),
        "inventory_transactions"=>("SELECT JSON_OBJECT('id',t.id,'product',p.name,'sku',v.sku,'quantity_delta',t.quantity_delta,'balance_after',t.balance_after,'reason',t.reason,'reference',t.reference,'user_id',t.user_id,'created_at',t.created_at) item FROM inventory_transactions t JOIN product_variants v ON v.id=t.variant_id JOIN products p ON p.id=v.product_id WHERE 1=1","p.name,v.sku,t.reason,t.reference","t.reason","t.created_at"),
        "imports"=>("SELECT JSON_OBJECT('id',po.id,'supplier',s.name,'status',po.status,'total',po.total,'received_at',po.received_at,'created_at',po.created_at) item FROM purchase_orders po JOIN suppliers s ON s.id=po.supplier_id WHERE 1=1","s.name","po.status","po.created_at"),
        "imei"=>("SELECT JSON_OBJECT('id',i.id,'imei',i.imei,'sku',v.sku,'product',p.name,'status',i.status,'order_item_id',i.order_item_id,'created_at',i.created_at) item FROM imeis i JOIN product_variants v ON v.id=i.variant_id JOIN products p ON p.id=v.product_id WHERE 1=1","i.imei,v.sku,p.name","i.status","i.id"),
        "promotions"=>("SELECT JSON_OBJECT('id',p.id,'code',p.code,'percent_off',p.percent_off,'min_subtotal',p.min_subtotal,'starts_at',p.starts_at,'ends_at',p.ends_at,'active',p.is_active) item FROM promotions p WHERE 1=1","p.code","p.is_active","p.id"),
        "warranties"=>("SELECT JSON_OBJECT('id',w.id,'order_item_id',w.order_item_id,'serial_number',w.serial_number,'starts_on',w.starts_on,'ends_on',w.ends_on,'status',w.status) item FROM warranties w WHERE 1=1","w.serial_number","w.status","w.ends_on"),
        "returns"=>("SELECT JSON_OBJECT('id',r.id,'order_number',o.number,'customer',u.name,'reason',r.reason,'status',r.status,'created_at',r.created_at) item FROM return_requests r JOIN orders o ON o.id=r.order_id JOIN users u ON u.id=r.user_id WHERE 1=1","o.number,u.name,r.reason","r.status","r.created_at"),
        "reviews"=>("SELECT JSON_OBJECT('id',r.id,'product',p.name,'customer',u.name,'rating',r.rating,'body',r.body,'status',r.status,'created_at',r.created_at) item FROM product_reviews r JOIN products p ON p.id=r.product_id JOIN users u ON u.id=r.user_id WHERE 1=1","p.name,u.name,r.body","r.status","r.created_at"),
        "users"=>("SELECT JSON_OBJECT('id',u.id,'name',u.name,'email',u.email,'phone',u.phone,'role',COALESCE((SELECT r.name FROM user_roles ur JOIN roles r ON r.id=ur.role_id WHERE ur.user_id=u.id ORDER BY r.id LIMIT 1),'none'),'active',u.is_active) item FROM users u WHERE u.deleted_at IS NULL AND NOT EXISTS (SELECT 1 FROM user_roles cu JOIN roles cr ON cr.id=cu.role_id WHERE cu.user_id=u.id AND cr.name='customer')","u.name,u.email,u.phone","u.is_active","u.name"),
        "roles"=>("SELECT JSON_OBJECT('id',r.id,'name',r.name,'label',r.label,'active',r.is_active) item FROM roles r WHERE 1=1","r.name,r.label","r.is_active","r.name"),
        "permissions"=>("SELECT JSON_OBJECT('id',p.id,'name',p.name,'label',p.label,'active',p.is_active,'roles',(SELECT COUNT(*) FROM role_permissions rp WHERE rp.permission_id=p.id)) item FROM permissions p WHERE 1=1","p.name,p.label","p.is_active","p.name"),
        "logs"=>("SELECT JSON_OBJECT('id',l.id,'user_id',l.user_id,'action',l.action,'subject_type',l.subject_type,'subject_id',l.subject_id,'metadata',l.metadata,'created_at',l.created_at) item FROM activity_logs l WHERE 1=1","l.action,l.subject_type","","l.created_at"),
        "settings"=>("SELECT JSON_OBJECT('key',s.key,'value',s.value,'updated_at',s.updated_at) item FROM settings s WHERE 1=1","s.key,s.value","","s.key"),
        _=>return Err(bad("Phân hệ không tồn tại.")),
    };
    let mut sql = select.to_string();
    if q.q.is_some() && !search_cols.is_empty() {
        sql.push_str(&format!(
            " AND ({})",
            search_cols
                .split(',')
                .map(|col| format!("{col} LIKE ?"))
                .collect::<Vec<_>>()
                .join(" OR ")
        ))
    }
    if q.status.is_some() && !status_col.is_empty() {
        sql.push_str(&format!(" AND {status_col}=?"))
    }
    if resource == "products" {
        let sort = match q.sort.as_deref() {
            Some("name") => "p.name",
            Some("created_at") => "p.created_at",
            Some("price") => "p.price",
            _ => "p.id",
        };
        let direction = if q.direction.as_deref() == Some("asc") {
            " ASC"
        } else {
            " DESC"
        };
        sql.push_str(&format!(" ORDER BY {sort}{direction}"))
    } else {
        let sort = match q.sort.as_deref() {
            Some("name") if default_sort.contains("name") => "name",
            Some("created_at") if default_sort.contains("created_at") => "created_at",
            Some("price") if resource == "products" => "p.price",
            Some("total") if resource == "orders" => "o.total",
            _ => default_sort,
        };
        let direction = if q.direction.as_deref() == Some("desc") {
            " DESC"
        } else {
            " ASC"
        };
        sql.push_str(&format!(" ORDER BY {sort}{direction}"))
    }
    let per_page = q.per_page.unwrap_or(25).clamp(1, 100);
    let page = q.page.unwrap_or(1).clamp(1, 100000);
    sql.push_str(" LIMIT ? OFFSET ?");
    let mut query = sqlx::query(&sql);
    if let Some(term) = q.q.as_ref().filter(|_| !search_cols.is_empty()) {
        let pattern = format!("%{}%", term);
        for _ in search_cols.split(',') {
            query = query.bind(pattern.clone())
        }
    }
    if let Some(status) = q.status.as_ref().filter(|_| !status_col.is_empty()) {
        query = query.bind(status)
    }
    let rows = query
        .bind(per_page)
        .bind((page - 1) * per_page)
        .fetch_all(&s.db)
        .await
        .map_err(internal)?;
    let mut data: Vec<Value> = rows.iter().map(|r| r.get("item")).collect();
    if resource == "orders" && !data.is_empty() {
        let order_ids = data
            .iter()
            .filter_map(|order| order.get("id").and_then(Value::as_u64))
            .collect::<Vec<_>>();
        if !order_ids.is_empty() {
            let marks = vec!["?"; order_ids.len()].join(",");

            let items_sql = format!("SELECT order_id,product_name,sku,color,storage,quantity,unit_price FROM order_items WHERE order_id IN ({marks}) ORDER BY order_id,id");
            let mut items_query = sqlx::query(&items_sql);
            for id in &order_ids {
                items_query = items_query.bind(id);
            }
            let item_rows = items_query.fetch_all(&s.db).await.map_err(internal)?;
            let mut items_by_order = std::collections::HashMap::<u64, Vec<Value>>::new();
            for item in item_rows {
                let order_id = item.get::<u64, _>("order_id");
                let quantity = item.get::<i32, _>("quantity");
                let unit_price = item.get::<i64, _>("unit_price");
                items_by_order.entry(order_id).or_default().push(json!({
                    "product_name": item.get::<String, _>("product_name"),
                    "sku": item.get::<String, _>("sku"),
                    "color": item.get::<String, _>("color"),
                    "storage": item.get::<String, _>("storage"),
                    "quantity": quantity,
                    "unit_price": unit_price,
                    "line_total": i64::from(quantity) * unit_price
                }));
            }

            let history_sql = format!("SELECT order_id,status,note,DATE_FORMAT(created_at,'%Y-%m-%d %H:%i:%s') AS created_at FROM order_status_histories WHERE order_id IN ({marks}) ORDER BY order_id,id");
            let mut history_query = sqlx::query(&history_sql);
            for id in &order_ids {
                history_query = history_query.bind(id);
            }
            let history_rows = history_query.fetch_all(&s.db).await.map_err(internal)?;
            let mut history_by_order = std::collections::HashMap::<u64, Vec<Value>>::new();
            for event in history_rows {
                history_by_order
                    .entry(event.get::<u64, _>("order_id"))
                    .or_default()
                    .push(json!({
                        "status": event.get::<String, _>("status"),
                        "note": event.get::<Option<String>, _>("note"),
                        "created_at": event.get::<Option<String>, _>("created_at")
                    }));
            }

            for order in &mut data {
                if let Some(object) = order.as_object_mut() {
                    let id = object.get("id").and_then(Value::as_u64).unwrap_or_default();
                    object.insert(
                        "items".into(),
                        Value::Array(items_by_order.remove(&id).unwrap_or_default()),
                    );
                    object.insert(
                        "history".into(),
                        Value::Array(history_by_order.remove(&id).unwrap_or_default()),
                    );
                }
            }
        }
    }
    if resource == "roles" && !data.is_empty() {
        let role_ids = data
            .iter()
            .filter_map(|role| role.get("id").and_then(Value::as_u64))
            .collect::<Vec<_>>();
        if !role_ids.is_empty() {
            let marks = vec!["?"; role_ids.len()].join(",");
            let sql = format!("SELECT rp.role_id,p.name FROM role_permissions rp JOIN permissions p ON p.id=rp.permission_id WHERE p.is_active=1 AND rp.role_id IN ({marks}) ORDER BY p.name");
            let mut query = sqlx::query(&sql);
            for id in &role_ids {
                query = query.bind(id);
            }
            let permissions = query.fetch_all(&s.db).await.map_err(internal)?;
            let mut names_by_role = std::collections::HashMap::<u64, Vec<Value>>::new();
            for permission in permissions {
                names_by_role
                    .entry(permission.get("role_id"))
                    .or_default()
                    .push(Value::String(permission.get("name")));
            }
            for role in &mut data {
                if let Some(object) = role.as_object_mut() {
                    let role_id = object.get("id").and_then(Value::as_u64).unwrap_or_default();
                    object.insert(
                        "permissions".into(),
                        Value::Array(names_by_role.remove(&role_id).unwrap_or_default()),
                    );
                }
            }
        }
    }
    Ok(Json(
        json!({"data":data,"page":page,"per_page":per_page,"has_more":data.len()==per_page as usize}),
    ))
}

fn str_value<'a>(v: &'a Value, key: &str) -> Result<&'a str> {
    v.get(key)
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|x| !x.is_empty())
        .ok_or_else(|| bad(format!("Thiếu trường {key}.")))
}
fn positive_id(v: &Value, key: &str) -> Result<u64> {
    v.get(key)
        .and_then(Value::as_u64)
        .filter(|x| *x > 0)
        .ok_or_else(|| bad(format!("Trường {key} không hợp lệ.")))
}
fn nonnegative_money(v: &Value, key: &str) -> Result<i64> {
    v.get(key)
        .and_then(Value::as_i64)
        .filter(|x| *x >= 0)
        .ok_or_else(|| bad(format!("Trường {key} không hợp lệ.")))
}
fn safe_image_url(value: Option<&Value>) -> Result<Option<String>> {
    let Some(raw) = value
        .and_then(Value::as_str)
        .map(str::trim)
        .filter(|x| !x.is_empty())
    else {
        return Ok(None);
    };
    if raw.len() > 2048
        || !(raw.starts_with("https://")
            || raw.starts_with("http://")
            || raw.starts_with("/images/"))
    {
        return Err(bad(
            "Ảnh sản phẩm phải là URL HTTP(S) hoặc đường dẫn /images/.",
        ));
    };
    Ok(Some(raw.into()))
}
fn slug(value: &str) -> String {
    let mut out = String::new();
    let mut dash = false;
    for ch in value.trim().chars() {
        if ch.is_alphanumeric() {
            if dash && !out.is_empty() {
                out.push('-')
            };
            out.extend(ch.to_lowercase());
            dash = false
        } else {
            dash = true
        }
    }
    out
}
fn duplicate_error(e: sqlx::Error) -> AppErr {
    if let sqlx::Error::Database(ref d) = e {
        if d.code().as_deref() == Some("1062") {
            return AppErr(
                StatusCode::CONFLICT,
                "duplicate",
                "Giá trị đã tồn tại.".into(),
            );
        }
    }
    internal(e)
}

async fn admin_create(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path(resource): axum::extract::Path<String>,
    Json(v): Json<Value>,
) -> Result<(StatusCode, Json<Value>)> {
    let permission = match resource.as_str() {
        "products" => "products.create",
        "categories" => "categories.manage",
        "brands" => "brands.manage",
        "suppliers" => "suppliers.manage",
        "promotions" => "promotions.manage",
        "users" => "users.manage",
        "settings" => "settings.manage",
        "imports" => "imports.create",
        "imei" => "imei.manage",
        _ => return Err(bad("Không thể tạo bản ghi trong phân hệ này.")),
    };
    let actor = authorize(&s.db, &headers, permission).await?;
    let mut tx = s.db.begin().await.map_err(internal)?;
    let (id, subject) = match resource.as_str() {
        "products" => {
            let name = str_value(&v, "name")?;
            let sku = str_value(&v, "sku")?;
            let brand = positive_id(&v, "brand_id")?;
            let price = nonnegative_money(&v, "price")?;
            if price == 0 {
                return Err(bad("Giá bán phải lớn hơn 0."));
            };
            let category = v.get("category_id").and_then(Value::as_u64);
            let image = safe_image_url(v.get("image_url"))?;
            let product_slug = v
                .get("slug")
                .and_then(Value::as_str)
                .map(slug)
                .filter(|x| !x.is_empty())
                .unwrap_or_else(|| slug(name));
            let exists = sqlx::query("SELECT id FROM brands WHERE id=? AND is_active=1")
                .bind(brand)
                .fetch_optional(&mut *tx)
                .await
                .map_err(internal)?;
            if exists.is_none() {
                return Err(bad("Thương hiệu không tồn tại hoặc đã ngừng hoạt động."));
            };
            let result=sqlx::query("INSERT INTO products(brand_id,category_id,sku,name,slug,description,image_url,price,cost,ram,storage,screen,cpu,battery,is_active,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,1,NOW(),NOW())").bind(brand).bind(category).bind(sku).bind(name).bind(&product_slug).bind(v.get("description").and_then(Value::as_str)).bind(image).bind(price).bind(v.get("cost").and_then(Value::as_i64).unwrap_or(0).max(0)).bind(v.get("ram").and_then(Value::as_str)).bind(v.get("storage").and_then(Value::as_str)).bind(v.get("screen").and_then(Value::as_str)).bind(v.get("cpu").and_then(Value::as_str)).bind(v.get("battery").and_then(Value::as_str)).execute(&mut *tx).await.map_err(duplicate_error)?;
            let product_id = result.last_insert_id();
            let variants=v.get("variants").and_then(Value::as_array).cloned().unwrap_or_else(||vec![json!({"sku":sku,"color":v.get("color").and_then(Value::as_str).unwrap_or("Mặc định"),"storage":v.get("storage").and_then(Value::as_str).unwrap_or(""),"price":price,"stock":v.get("stock").and_then(Value::as_i64).unwrap_or(0)})]);
            if variants.is_empty() || variants.len() > 20 {
                return Err(bad("Sản phẩm cần từ 1 đến 20 biến thể."));
            };
            for item in variants {
                let vsku = str_value(&item, "sku")?;
                let color = str_value(&item, "color")?;
                let storage = str_value(&item, "storage")?;
                let vprice = nonnegative_money(&item, "price")?;
                let stock = item
                    .get("stock")
                    .and_then(Value::as_i64)
                    .filter(|x| *x >= 0 && *x <= i32::MAX as i64)
                    .ok_or_else(|| bad("Tồn kho biến thể không hợp lệ."))?
                    as i32;
                let vid=sqlx::query("INSERT INTO product_variants(product_id,sku,color,storage,price,is_active,created_at,updated_at) VALUES(?,?,?,?,?,1,NOW(),NOW())").bind(product_id).bind(vsku).bind(color).bind(storage).bind(vprice).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
                sqlx::query("INSERT INTO inventories(variant_id,on_hand,reserved,created_at,updated_at) VALUES(?,?,0,NOW(),NOW())").bind(vid).bind(stock).execute(&mut *tx).await.map_err(internal)?;
                if stock > 0 {
                    sqlx::query("INSERT INTO inventory_transactions(variant_id,user_id,quantity_delta,balance_after,reason,reference,created_at,updated_at) VALUES(?,?,?,?,'opening','product.create',NOW(),NOW())").bind(vid).bind(actor).bind(stock).bind(stock).execute(&mut *tx).await.map_err(internal)?;
                }
            }
            (product_id, sku.to_string())
        }
        "categories" => {
            let name = str_value(&v, "name")?;
            let category_slug = v
                .get("slug")
                .and_then(Value::as_str)
                .map(slug)
                .filter(|x| !x.is_empty())
                .unwrap_or_else(|| slug(name));
            let parent = v.get("parent_id").and_then(Value::as_u64);
            let id=sqlx::query("INSERT INTO categories(name,slug,parent_id,is_active,created_at,updated_at) VALUES(?,?,?,1,NOW(),NOW())").bind(name).bind(category_slug).bind(parent).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            (id, name.to_string())
        }
        "brands" => {
            let name = str_value(&v, "name")?;
            let brand_slug = v
                .get("slug")
                .and_then(Value::as_str)
                .map(slug)
                .filter(|x| !x.is_empty())
                .unwrap_or_else(|| slug(name));
            let id=sqlx::query("INSERT INTO brands(name,slug,is_active,created_at,updated_at) VALUES(?,?,1,NOW(),NOW())").bind(name).bind(brand_slug).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            (id, name.to_string())
        }
        "suppliers" => {
            let name = str_value(&v, "name")?;
            let phone = v.get("phone").and_then(Value::as_str);
            let email = v.get("email").and_then(Value::as_str);
            let address = v.get("address").and_then(Value::as_str);
            let id=sqlx::query("INSERT INTO suppliers(name,phone,email,address,is_active,created_at,updated_at) VALUES(?,?,?,?,1,NOW(),NOW())").bind(name).bind(phone).bind(email).bind(address).execute(&mut *tx).await.map_err(internal)?.last_insert_id();
            (id, name.to_string())
        }
        "promotions" => {
            let code = str_value(&v, "code")?.to_ascii_uppercase();
            let percent =
                v.get("percent_off")
                    .and_then(Value::as_u64)
                    .filter(|x| (1..=100).contains(x))
                    .ok_or_else(|| bad("Phần trăm giảm phải từ 1 đến 100."))? as u8;
            let minimum = nonnegative_money(&v, "min_subtotal")?;
            let starts = v.get("starts_at").and_then(Value::as_str);
            let ends = v.get("ends_at").and_then(Value::as_str);
            let id=sqlx::query("INSERT INTO promotions(code,percent_off,min_subtotal,starts_at,ends_at,is_active,created_at,updated_at) VALUES(?,?,?,?,?,1,NOW(),NOW())").bind(code).bind(percent).bind(minimum).bind(starts).bind(ends).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            (id, "promotion".into())
        }
        "users" => {
            let name = str_value(&v, "name")?;
            let email = str_value(&v, "email")?.to_ascii_lowercase();
            let phone = str_value(&v, "phone")?;
            let password = str_value(&v, "password")?;
            if password.len() < 12 {
                return Err(bad("Mật khẩu nhân viên cần ít nhất 12 ký tự."));
            };
            let role_name = str_value(&v, "role")?;
            if role_name == "administrator" || role_name == "customer" {
                return Err(bad("Vai trò nhân viên không hợp lệ."));
            };
            let role = sqlx::query("SELECT id FROM roles WHERE name=? AND is_active=1")
                .bind(role_name)
                .fetch_optional(&mut *tx)
                .await
                .map_err(internal)?
                .ok_or_else(|| bad("Vai trò không tồn tại hoặc đã tắt."))?;
            let hash = Argon2::default()
                .hash_password(password.as_bytes(), &SaltString::generate(&mut OsRng))
                .map_err(internal)?
                .to_string();
            let id=sqlx::query("INSERT INTO users(name,email,phone,password,is_active,created_at,updated_at) VALUES(?,?,?,?,1,NOW(),NOW())").bind(name).bind(email).bind(phone).bind(hash).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            sqlx::query("INSERT INTO user_roles(user_id,role_id) VALUES(?,?)")
                .bind(id)
                .bind(role.get::<u64, _>("id"))
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            (id, name.to_string())
        }
        "roles" => {
            let name = str_value(&v, "name")?;
            let label = str_value(&v, "label")?;
            if name.len() > 64
                || !name
                    .chars()
                    .all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '_' || c == '-')
                || matches!(name, "administrator" | "customer")
            {
                return Err(bad(
                    "Mã vai trò chỉ được dùng chữ thường, số, gạch ngang hoặc gạch dưới.",
                ));
            };
            let id=sqlx::query("INSERT INTO roles(name,label,is_active,created_at,updated_at) VALUES(?,?,1,NOW(),NOW())").bind(name).bind(label).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            let names = v
                .get("permissions")
                .and_then(Value::as_array)
                .cloned()
                .unwrap_or_default();
            if names.len() > 100 {
                return Err(bad("Vai trò có quá nhiều quyền."));
            };
            for name in names {
                let permission = name
                    .as_str()
                    .ok_or_else(|| bad("Tên quyền không hợp lệ."))?;
                let row = sqlx::query("SELECT id FROM permissions WHERE name=? AND is_active=1")
                    .bind(permission)
                    .fetch_optional(&mut *tx)
                    .await
                    .map_err(internal)?
                    .ok_or_else(|| bad("Một quyền không tồn tại hoặc đã tắt."))?;
                sqlx::query("INSERT INTO role_permissions(role_id,permission_id) VALUES(?,?)")
                    .bind(id)
                    .bind(row.get::<u64, _>("id"))
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
            }
            (id, name.to_string())
        }
        "permissions" => {
            let name = str_value(&v, "name")?;
            let label = str_value(&v, "label")?;
            if name.len() > 120
                || !name.chars().all(|c| {
                    c.is_ascii_lowercase() || c.is_ascii_digit() || c == '.' || c == '_' || c == '-'
                })
            {
                return Err(bad(
                    "Mã quyền chỉ được dùng chữ thường, số, dấu chấm, gạch ngang hoặc gạch dưới.",
                ));
            };
            let id=sqlx::query("INSERT INTO permissions(name,label,is_active,created_at,updated_at) VALUES(?,?,1,NOW(),NOW())").bind(name).bind(label).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            (id, name.to_string())
        }
        "settings" => {
            let key = str_value(&v, "key")?;
            let value = v
                .get("value")
                .map(Value::to_string)
                .unwrap_or_else(|| "null".into());
            sqlx::query("INSERT INTO settings(`key`,value,created_at,updated_at) VALUES(?,?,NOW(),NOW()) ON DUPLICATE KEY UPDATE value=VALUES(value),updated_at=NOW()").bind(key).bind(value).execute(&mut *tx).await.map_err(internal)?;
            (0, key.to_string())
        }
        "imei" => {
            let variant = positive_id(&v, "variant_id")?;
            let imei = str_value(&v, "imei")?;
            if !(14..=32).contains(&imei.len()) || !imei.chars().all(|c| c.is_ascii_alphanumeric())
            {
                return Err(bad("IMEI phải có từ 14 đến 32 ký tự chữ hoặc số."));
            };
            let id=sqlx::query("INSERT INTO imeis(variant_id,imei,status,created_at,updated_at) VALUES(?,?,'in_stock',NOW(),NOW())").bind(variant).bind(imei).execute(&mut *tx).await.map_err(duplicate_error)?.last_insert_id();
            (id, imei.to_string())
        }
        "imports" => {
            let supplier = positive_id(&v, "supplier_id")?;
            let lines = v
                .get("items")
                .and_then(Value::as_array)
                .filter(|x| !x.is_empty() && x.len() <= 100)
                .ok_or_else(|| bad("Phiếu nhập cần ít nhất một dòng hàng."))?;
            let po=sqlx::query("INSERT INTO purchase_orders(supplier_id,created_by,status,total,created_at,updated_at) VALUES(?,?,'draft',0,NOW(),NOW())").bind(supplier).bind(actor).execute(&mut *tx).await.map_err(internal)?.last_insert_id();
            let mut total = 0_i64;
            for line in lines {
                let variant = positive_id(line, "variant_id")?;
                let quantity = line
                    .get("quantity")
                    .and_then(Value::as_i64)
                    .filter(|x| *x > 0 && *x <= i32::MAX as i64)
                    .ok_or_else(|| bad("Số lượng nhập không hợp lệ."))?
                    as i32;
                let cost = nonnegative_money(line, "unit_cost")?;
                let line_total = cost
                    .checked_mul(quantity as i64)
                    .ok_or_else(|| bad("Tổng giá trị phiếu nhập quá lớn."))?;
                total = total
                    .checked_add(line_total)
                    .ok_or_else(|| bad("Tổng giá trị phiếu nhập quá lớn."))?;
                sqlx::query("INSERT INTO purchase_order_items(purchase_order_id,variant_id,quantity,unit_cost,created_at,updated_at) VALUES(?,?,?,?,NOW(),NOW())").bind(po).bind(variant).bind(quantity).bind(cost).execute(&mut *tx).await.map_err(internal)?;
            }
            sqlx::query("UPDATE purchase_orders SET total=?,updated_at=NOW() WHERE id=?")
                .bind(total)
                .bind(po)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            (po, "purchase_order".into())
        }
        _ => return Err(bad("Không thể tạo bản ghi trong phân hệ này.")),
    };
    sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,metadata,created_at,updated_at) VALUES(?,?,?,NULL,JSON_OBJECT('resource_id',?),NOW(),NOW())").bind(actor).bind(format!("{}.created",resource)).bind(resource.as_str()).bind(id).execute(&mut *tx).await.map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok((
        StatusCode::CREATED,
        Json(json!({"data":{"id":id,"label":subject}})),
    ))
}

async fn report_data(
    State(s): State<App>,
    headers: HeaderMap,
    Query(_q): Query<AdminQuery>,
) -> Result<Json<Value>> {
    authorize(&s.db, &headers, "reports.view").await?;
    let totals=sqlx::query("SELECT CAST(COALESCE(SUM(CASE WHEN status='completed' THEN total ELSE 0 END),0) AS SIGNED) revenue,CAST(COUNT(*) AS SIGNED) orders,CAST(COUNT(DISTINCT user_id) AS SIGNED) customers FROM orders WHERE created_at>=DATE_SUB(CURDATE(),INTERVAL 30 DAY)").fetch_one(&s.db).await.map_err(internal)?;
    let inventory=sqlx::query("SELECT CAST(COALESCE(SUM(stock),0) AS SIGNED) units,CAST(SUM(CASE WHEN stock<=5 THEN 1 ELSE 0 END) AS SIGNED) low_stock FROM (SELECT p.id,SUM(i.on_hand-i.reserved) stock FROM products p JOIN product_variants v ON v.product_id=p.id JOIN inventories i ON i.variant_id=v.id WHERE p.sku NOT LIKE 'PTTKHT-%' AND p.is_active=1 AND p.deleted_at IS NULL GROUP BY p.id) product_stock").fetch_one(&s.db).await.map_err(internal)?;
    let daily=sqlx::query("SELECT DATE(created_at) day,CAST(COALESCE(SUM(CASE WHEN status='completed' THEN total ELSE 0 END),0) AS SIGNED) revenue,CAST(COUNT(*) AS SIGNED) orders FROM orders WHERE created_at>=DATE_SUB(CURDATE(),INTERVAL 30 DAY) GROUP BY DATE(created_at) ORDER BY day").fetch_all(&s.db).await.map_err(internal)?;
    let statuses=sqlx::query("SELECT status,CAST(COUNT(*) AS SIGNED) count FROM orders WHERE created_at>=DATE_SUB(CURDATE(),INTERVAL 30 DAY) GROUP BY status").fetch_all(&s.db).await.map_err(internal)?;
    let brand_sales=sqlx::query("SELECT b.name,CAST(COALESCE(SUM(oi.unit_price*oi.quantity),0) AS SIGNED) revenue FROM order_items oi JOIN orders o ON o.id=oi.order_id JOIN product_variants v ON v.id=oi.variant_id JOIN products p ON p.id=v.product_id JOIN brands b ON b.id=p.brand_id WHERE o.status='completed' AND o.created_at>=DATE_SUB(CURDATE(),INTERVAL 30 DAY) GROUP BY b.id,b.name ORDER BY revenue DESC LIMIT 8").fetch_all(&s.db).await.map_err(internal)?;
    let recent=sqlx::query("SELECT id,number,recipient,total,status,DATE_FORMAT(created_at,'%Y-%m-%d %H:%i:%s') created_at FROM orders WHERE created_at>=DATE_SUB(CURDATE(),INTERVAL 30 DAY) ORDER BY created_at DESC,id DESC LIMIT 5").fetch_all(&s.db).await.map_err(internal)?;
    let low_stock=sqlx::query("SELECT p.sku,p.name product,CAST(SUM(i.on_hand-i.reserved) AS SIGNED) available FROM products p JOIN product_variants v ON v.product_id=p.id JOIN inventories i ON i.variant_id=v.id WHERE p.sku NOT LIKE 'PTTKHT-%' AND p.is_active=1 AND p.deleted_at IS NULL GROUP BY p.id,p.sku,p.name HAVING available<=5 ORDER BY available,p.sku LIMIT 20").fetch_all(&s.db).await.map_err(internal)?;
    let top=sqlx::query("SELECT oi.product_name name,CAST(SUM(oi.quantity) AS SIGNED) quantity,CAST(SUM(oi.unit_price*oi.quantity) AS SIGNED) gross FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE o.status='completed' AND o.created_at>=DATE_SUB(CURDATE(),INTERVAL 30 DAY) GROUP BY oi.product_name ORDER BY quantity DESC LIMIT 10").fetch_all(&s.db).await.map_err(internal)?;
    Ok(Json(
        json!({"data":{"period_days":30,"revenue":totals.get::<i64,_>("revenue"),"orders":totals.get::<i64,_>("orders"),"customers":totals.get::<i64,_>("customers"),"inventory_units":inventory.get::<Option<i64>,_>("units").unwrap_or(0),"low_stock_variants":inventory.get::<Option<i64>,_>("low_stock").unwrap_or(0),"statuses":statuses.into_iter().map(|r|json!({"status":r.get::<String,_>("status"),"count":r.get::<i64,_>("count")})).collect::<Vec<_>>(),"brand_sales":brand_sales.into_iter().map(|r|json!({"name":r.get::<String,_>("name"),"revenue":r.get::<i64,_>("revenue")})).collect::<Vec<_>>(),"recent_orders":recent.into_iter().map(|r|json!({"id":r.get::<u64,_>("id"),"number":r.get::<String,_>("number"),"customer":r.get::<String,_>("recipient"),"total":r.get::<i64,_>("total"),"status":r.get::<String,_>("status"),"created_at":r.get::<String,_>("created_at")})).collect::<Vec<_>>(),"low_stock":low_stock.into_iter().map(|r|json!({"sku":r.get::<String,_>("sku"),"product":r.get::<String,_>("product"),"available":r.get::<i64,_>("available")})).collect::<Vec<_>>(),"daily":daily.into_iter().map(|r|json!({"day":r.get::<chrono::NaiveDate,_>("day"),"revenue":r.get::<i64,_>("revenue"),"orders":r.get::<i64,_>("orders")})).collect::<Vec<_>>(),"top_products":top.into_iter().map(|r|json!({"name":r.get::<String,_>("name"),"quantity":r.get::<i64,_>("quantity"),"gross":r.get::<i64,_>("gross")})).collect::<Vec<_>>()}}),
    ))
}

async fn receive_purchase_tx(
    tx: &mut Transaction<'_, MySql>,
    purchase_id: u64,
    actor: u64,
) -> Result<()> {
    let po = sqlx::query("SELECT status FROM purchase_orders WHERE id=? FOR UPDATE")
        .bind(purchase_id)
        .fetch_optional(&mut **tx)
        .await
        .map_err(internal)?
        .ok_or_else(|| bad("Phiếu nhập không tồn tại."))?;
    if po.get::<String, _>("status") != "draft" {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "already_processed",
            "Phiếu nhập không còn ở trạng thái chờ nhận.".into(),
        ));
    }
    let lines=sqlx::query("SELECT poi.variant_id,poi.quantity,poi.unit_cost,pv.product_id FROM purchase_order_items poi JOIN product_variants pv ON pv.id=poi.variant_id WHERE poi.purchase_order_id=? ORDER BY poi.variant_id FOR UPDATE").bind(purchase_id).fetch_all(&mut **tx).await.map_err(internal)?;
    if lines.is_empty() {
        return Err(bad("Phiếu nhập không có sản phẩm."));
    }
    for line in lines {
        let variant: u64 = line.get("variant_id");
        let quantity: i32 = line.get("quantity");
        let unit_cost: i64 = line.get("unit_cost");
        let product: u64 = line.get("product_id");
        let inventory =
            sqlx::query("SELECT on_hand,reserved FROM inventories WHERE variant_id=? FOR UPDATE")
                .bind(variant)
                .fetch_optional(&mut **tx)
                .await
                .map_err(internal)?
                .ok_or_else(|| bad("Không tìm thấy dòng tồn kho."))?;
        let old: i32 = inventory.get("on_hand");
        let new = old
            .checked_add(quantity)
            .ok_or_else(|| bad("Số lượng tồn kho vượt giới hạn."))?;
        let old_cost: i64 = sqlx::query("SELECT cost FROM products WHERE id=? FOR UPDATE")
            .bind(product)
            .fetch_one(&mut **tx)
            .await
            .map_err(internal)?
            .get("cost");
        let stock_before:i64=sqlx::query("SELECT CAST(COALESCE(SUM(i.on_hand-i.reserved),0) AS SIGNED) stock FROM inventories i JOIN product_variants v ON v.id=i.variant_id WHERE v.product_id=?").bind(product).fetch_one(&mut **tx).await.map_err(internal)?.get("stock");
        sqlx::query("UPDATE inventories SET on_hand=?,updated_at=NOW() WHERE variant_id=?")
            .bind(new)
            .bind(variant)
            .execute(&mut **tx)
            .await
            .map_err(internal)?;
        sqlx::query("INSERT INTO inventory_transactions(variant_id,user_id,quantity_delta,balance_after,reason,reference,created_at,updated_at) VALUES(?,?,?,?, 'purchase_received',?,NOW(),NOW())").bind(variant).bind(actor).bind(quantity).bind(new-inventory.get::<i32,_>("reserved")).bind(purchase_id.to_string()).execute(&mut **tx).await.map_err(internal)?;
        let stock_after = stock_before + quantity as i64;
        let weighted = if stock_after == 0 || old_cost == 0 {
            unit_cost
        } else {
            (((old_cost as i128 * stock_before as i128) + (unit_cost as i128 * quantity as i128))
                / stock_after as i128) as i64
        };
        sqlx::query("UPDATE products SET cost=?,updated_at=NOW() WHERE id=?")
            .bind(weighted)
            .bind(product)
            .execute(&mut **tx)
            .await
            .map_err(internal)?;
    }
    sqlx::query("UPDATE purchase_orders SET status='received',received_at=NOW(),updated_at=NOW() WHERE id=?").bind(purchase_id).execute(&mut **tx).await.map_err(internal)?;
    sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,created_at,updated_at) VALUES(?,'imports.received','purchase_orders',?,NOW(),NOW())").bind(actor).bind(purchase_id).execute(&mut **tx).await.map_err(internal)?;
    Ok(())
}

async fn order_transition_tx(
    tx: &mut Transaction<'_, MySql>,
    order_id: u64,
    target: &str,
    actor: Option<u64>,
    note: Option<&str>,
    mail_event: Option<&str>,
) -> Result<()> {
    let order = sqlx::query(
        "SELECT status,payment_method,stock_released FROM orders WHERE id=? FOR UPDATE",
    )
    .bind(order_id)
    .fetch_optional(&mut **tx)
    .await
    .map_err(internal)?
    .ok_or_else(|| bad("Đơn hàng không tồn tại."))?;
    let current: String = order.get("status");
    let method: String = order.get("payment_method");
    let released: bool = order.get("stock_released");
    let allowed = matches!(
        (current.as_str(), target),
        ("pending", "confirmed" | "cancelled")
            | ("confirmed", "processing" | "cancelled")
            | ("processing", "shipped" | "cancelled")
            | ("shipped", "completed")
    );
    if !allowed {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "invalid_transition",
            format!("Không thể chuyển đơn từ {current} sang {target}."),
        ));
    }
    if target == "confirmed" && method != "cod" {
        let paid: Option<u64> = sqlx::query("SELECT id FROM payments WHERE order_id=? AND status='paid' LIMIT 1")
            .bind(order_id)
            .fetch_optional(&mut **tx)
            .await
            .map_err(internal)?
            .map(|row| row.get("id"));
        if paid.is_none() {
            return Err(AppErr(StatusCode::CONFLICT, "payment_unconfirmed", "Chỉ xác nhận đơn chuyển khoản sau khi đã xác nhận thanh toán.".into()));
        }
    }
    if target == "cancelled" {
        if !released {
            let items=sqlx::query("SELECT variant_id,quantity FROM order_items WHERE order_id=? AND variant_id IS NOT NULL ORDER BY variant_id FOR UPDATE").bind(order_id).fetch_all(&mut **tx).await.map_err(internal)?;
            for item in items {
                let variant: u64 = item.get("variant_id");
                let qty: i32 = item.get("quantity");
                let row = sqlx::query(
                    "SELECT on_hand,reserved FROM inventories WHERE variant_id=? FOR UPDATE",
                )
                .bind(variant)
                .fetch_one(&mut **tx)
                .await
                .map_err(internal)?;
                let on_hand: i32 = row.get("on_hand");
                let reserved: i32 = row.get("reserved");
                let balance = on_hand
                    .checked_add(qty)
                    .ok_or_else(|| bad("Tồn kho vượt giới hạn."))?;
                sqlx::query("UPDATE inventories SET on_hand=?,updated_at=NOW() WHERE variant_id=?")
                    .bind(balance)
                    .bind(variant)
                    .execute(&mut **tx)
                    .await
                    .map_err(internal)?;
                sqlx::query("INSERT INTO inventory_transactions(variant_id,user_id,quantity_delta,balance_after,reason,reference,created_at,updated_at) VALUES(?,?,?,?, 'order_cancelled',?,NOW(),NOW())").bind(variant).bind(actor).bind(qty).bind(balance-reserved).bind(order_id.to_string()).execute(&mut **tx).await.map_err(internal)?;
            }
            sqlx::query("UPDATE orders SET stock_released=1 WHERE id=?")
                .bind(order_id)
                .execute(&mut **tx)
                .await
                .map_err(internal)?;
        }
        sqlx::query("UPDATE payments SET status=CASE WHEN status='paid' THEN 'refund_pending' ELSE 'voided' END,updated_at=NOW() WHERE order_id=? AND status NOT IN ('refunded','voided','expired')").bind(order_id).execute(&mut **tx).await.map_err(internal)?;
    }
    if target == "completed" {
        if method != "cod" {
            let paid: Option<u64> =
                sqlx::query("SELECT id FROM payments WHERE order_id=? AND status='paid' LIMIT 1")
                    .bind(order_id)
                    .fetch_optional(&mut **tx)
                    .await
                    .map_err(internal)?
                    .map(|r| r.get("id"));
            if paid.is_none() {
                return Err(AppErr(
                    StatusCode::CONFLICT,
                    "payment_unconfirmed",
                    "Chỉ hoàn tất đơn trực tuyến sau khi xác nhận thanh toán.".into(),
                ));
            }
        } else {
            sqlx::query("UPDATE payments SET status='paid',updated_at=NOW() WHERE order_id=? AND status='pending'").bind(order_id).execute(&mut **tx).await.map_err(internal)?;
        }
        sqlx::query("INSERT IGNORE INTO warranties(order_item_id,starts_on,ends_on,status,created_at,updated_at) SELECT oi.id,CURDATE(),DATE_ADD(CURDATE(),INTERVAL 12 MONTH),'active',NOW(),NOW() FROM order_items oi WHERE oi.order_id=? AND oi.variant_id IS NOT NULL").bind(order_id).execute(&mut **tx).await.map_err(internal)?;
        sqlx::query("UPDATE orders SET completed_at=COALESCE(completed_at,NOW()) WHERE id=?")
            .bind(order_id)
            .execute(&mut **tx)
            .await
            .map_err(internal)?;
    }
    sqlx::query("UPDATE orders SET status=?,updated_at=NOW() WHERE id=?")
        .bind(target)
        .bind(order_id)
        .execute(&mut **tx)
        .await
        .map_err(internal)?;
    sqlx::query("INSERT INTO order_status_histories(order_id,status,note,user_id,created_at,updated_at) VALUES(?,?,?, ?,NOW(),NOW())").bind(order_id).bind(target).bind(note.map(str::to_owned).unwrap_or_else(|| format!("Cập nhật trạng thái: {target}"))).bind(actor).execute(&mut **tx).await.map_err(internal)?;
    sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,created_at,updated_at) VALUES(?,?, 'orders',?,NOW(),NOW())").bind(actor).bind(format!("orders.{target}")).bind(order_id).execute(&mut **tx).await.map_err(internal)?;
    let mail = sqlx::query("SELECT o.number,o.total,o.recipient,o.payment_method,u.email FROM orders o LEFT JOIN users u ON u.id=o.user_id WHERE o.id=?")
        .bind(order_id)
        .fetch_one(&mut **tx)
        .await
        .map_err(internal)?;
    let number: String = mail.get("number");
    let event = mail_event.map(str::to_owned).unwrap_or_else(|| format!("status_{target}"));
    let recipient: Option<String> = mail.get("email");
    let dedupe_key = format!("order:{number}:{event}");
    let payload = json!({
            "event": event,
            "number": number.clone(),
            "status": target,
            "status_label": target,
            "recipient": mail.get::<String, _>("recipient"),
            "payment_method": mail.get::<String, _>("payment_method"),
            "total": mail.get::<i64, _>("total"),
            "note": note,
        });
    enqueue_mail_tx(tx, recipient.as_deref(), &dedupe_key, payload).await?;
    Ok(())
}

async fn me_orders(State(s): State<App>, headers: HeaderMap) -> Result<Json<Value>> {
    let uid = customer_id(&s.db, &headers).await?;
    let rows=sqlx::query("SELECT id,number,status,payment_method,subtotal,discount,shipping_fee,total,recipient,phone,shipping_address,DATE_FORMAT(created_at,'%Y-%m-%d %H:%i:%s') created_at,DATE_FORMAT(completed_at,'%Y-%m-%d %H:%i:%s') completed_at FROM orders WHERE user_id=? ORDER BY id DESC LIMIT 100").bind(uid).fetch_all(&s.db).await.map_err(internal)?;
    let mut data = Vec::new();
    for row in rows {
        let id: u64 = row.get("id");
        let payment_row = sqlx::query("SELECT method,status,amount,reference,DATE_FORMAT(expires_at,'%Y-%m-%dT%H:%i:%s') AS expires_at,COALESCE(GREATEST(TIMESTAMPDIFF(SECOND,NOW(),expires_at),0),0) AS expires_in_seconds,(expires_at IS NULL OR expires_at>NOW()) AS not_expired FROM payments WHERE order_id=? ORDER BY id DESC LIMIT 1")
            .bind(id)
            .fetch_optional(&s.db)
            .await
            .map_err(internal)?;
        let payment = payment_row.map(|payment| {
            let method: String = payment.get("method");
            let status: String = payment.get("status");
            let amount: i64 = payment.get("amount");
            let expires_at: Option<String> = payment.get("expires_at");
            let expires_in_seconds: i64 = payment.get("expires_in_seconds");
            let not_expired: bool = payment.get("not_expired");
            let qr = if status == "awaiting_confirmation" && not_expired {
                expires_at
                    .as_deref()
                    .and_then(|expires| viet_qr_details(&row.get::<String, _>("number"), amount, expires, expires_in_seconds))
            } else {
                None
            };
            json!({"method":method,"status":status,"amount":amount,"reference":payment.get::<Option<String>,_>("reference"),"expires_at":expires_at,"expires_in_seconds":expires_in_seconds,"qr":qr})
        });
        let items=sqlx::query("SELECT id,product_name,sku,color,storage,quantity,unit_price FROM order_items WHERE order_id=? ORDER BY id").bind(id).fetch_all(&s.db).await.map_err(internal)?;
        let history=sqlx::query("SELECT status,note,DATE_FORMAT(created_at,'%Y-%m-%d %H:%i:%s') created_at FROM order_status_histories WHERE order_id=? ORDER BY id").bind(id).fetch_all(&s.db).await.map_err(internal)?;
        data.push(json!({"id":id,"number":row.get::<String,_>("number"),"status":row.get::<String,_>("status"),"payment_method":row.get::<String,_>("payment_method"),"payment":payment,"subtotal":row.get::<i64,_>("subtotal"),"discount":row.get::<i64,_>("discount"),"shipping_fee":row.get::<i64,_>("shipping_fee"),"total":row.get::<i64,_>("total"),"recipient":row.get::<String,_>("recipient"),"phone":row.get::<String,_>("phone"),"shipping_address":row.get::<String,_>("shipping_address"),"created_at":row.get::<Option<String>,_>("created_at"),"completed_at":row.get::<Option<String>,_>("completed_at"),"items":items.into_iter().map(|item|json!({"id":item.get::<u64,_>("id"),"product_name":item.get::<String,_>("product_name"),"sku":item.get::<String,_>("sku"),"color":item.get::<String,_>("color"),"storage":item.get::<String,_>("storage"),"quantity":item.get::<i32,_>("quantity"),"unit_price":item.get::<i64,_>("unit_price")})).collect::<Vec<_>>(),"history":history.into_iter().map(|event|json!({"status":event.get::<String,_>("status"),"note":event.get::<Option<String>,_>("note"),"created_at":event.get::<Option<String>,_>("created_at")})).collect::<Vec<_>>() }));
    }
    Ok(Json(json!({"data":data})))
}
async fn me_wishlist(State(s): State<App>, headers: HeaderMap) -> Result<Json<Value>> {
    let uid = customer_id(&s.db, &headers).await?;
    let rows=sqlx::query("SELECT p.id,p.name,p.brand_id,b.name brand,p.price,p.image_url,COALESCE(SUM(i.on_hand-i.reserved),0) stock FROM wishlists w JOIN products p ON p.id=w.product_id JOIN brands b ON b.id=p.brand_id LEFT JOIN product_variants v ON v.product_id=p.id AND v.is_active=1 LEFT JOIN inventories i ON i.variant_id=v.id WHERE w.user_id=? AND p.is_active=1 AND p.deleted_at IS NULL GROUP BY p.id,b.name ORDER BY w.id DESC").bind(uid).fetch_all(&s.db).await.map_err(internal)?;
    Ok(Json(
        json!({"data":rows.into_iter().map(|r|json!({"id":r.get::<u64,_>("id"),"name":r.get::<String,_>("name"),"brand":r.get::<String,_>("brand"),"price":r.get::<i64,_>("price"),"image":r.get::<Option<String>,_>("image_url"),"stock":r.get::<i64,_>("stock")})).collect::<Vec<_>>()}),
    ))
}
async fn save_wishlist(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path(product): axum::extract::Path<u64>,
) -> Result<Json<Value>> {
    let uid = customer_id(&s.db, &headers).await?;
    let exists =
        sqlx::query("SELECT id FROM products WHERE id=? AND is_active=1 AND deleted_at IS NULL")
            .bind(product)
            .fetch_optional(&s.db)
            .await
            .map_err(internal)?;
    if exists.is_none() {
        return Err(AppErr(
            StatusCode::NOT_FOUND,
            "not_found",
            "Không tìm thấy sản phẩm.".into(),
        ));
    };
    sqlx::query("INSERT IGNORE INTO wishlists(user_id,product_id,created_at,updated_at) VALUES(?,?,NOW(),NOW())").bind(uid).bind(product).execute(&s.db).await.map_err(internal)?;
    Ok(Json(json!({"ok":true})))
}
async fn remove_wishlist(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path(product): axum::extract::Path<u64>,
) -> Result<Json<Value>> {
    let uid = customer_id(&s.db, &headers).await?;
    sqlx::query("DELETE FROM wishlists WHERE user_id=? AND product_id=?")
        .bind(uid)
        .bind(product)
        .execute(&s.db)
        .await
        .map_err(internal)?;
    Ok(Json(json!({"ok":true})))
}
#[derive(Deserialize)]
struct ReturnInput {
    order_id: u64,
    reason: String,
}
async fn request_return(
    State(s): State<App>,
    headers: HeaderMap,
    Json(v): Json<ReturnInput>,
) -> Result<(StatusCode, Json<Value>)> {
    let uid = customer_id(&s.db, &headers).await?;
    if v.reason.trim().len() < 10 || v.reason.len() > 2000 {
        return Err(bad("Vui lòng mô tả lý do đổi trả từ 10 đến 2000 ký tự."));
    };
    let mut tx = s.db.begin().await.map_err(internal)?;
    let order =
        sqlx::query("SELECT status,(completed_at IS NULL OR completed_at<DATE_SUB(NOW(),INTERVAL 7 DAY)) return_window_closed FROM orders WHERE id=? AND user_id=? FOR UPDATE")
            .bind(v.order_id)
            .bind(uid)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .ok_or_else(|| bad("Không tìm thấy đơn hàng."))?;
    if order.get::<String, _>("status") != "completed" || order.get::<i64,_>("return_window_closed") != 0 {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "return_window_closed",
            "Yêu cầu đổi trả chỉ được gửi trong 7 ngày sau khi hoàn tất đơn.".into(),
        ));
    };
    let old=sqlx::query("SELECT id FROM return_requests WHERE order_id=? AND user_id=? AND status NOT IN ('rejected','refunded') LIMIT 1").bind(v.order_id).bind(uid).fetch_optional(&mut *tx).await.map_err(internal)?;
    if old.is_some() {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "return_exists",
            "Đơn hàng đã có yêu cầu đổi trả đang xử lý.".into(),
        ));
    };
    let id=sqlx::query("INSERT INTO return_requests(order_id,user_id,reason,status,created_at,updated_at) VALUES(?,?,?,'requested',NOW(),NOW())").bind(v.order_id).bind(uid).bind(v.reason.trim()).execute(&mut *tx).await.map_err(internal)?.last_insert_id();
    tx.commit().await.map_err(internal)?;
    Ok((
        StatusCode::CREATED,
        Json(json!({"data":{"id":id,"status":"requested"}})),
    ))
}
#[derive(Deserialize)]
struct ReviewInput {
    order_item_id: u64,
    rating: u8,
    body: String,
}
async fn create_review(
    State(s): State<App>,
    headers: HeaderMap,
    Json(v): Json<ReviewInput>,
) -> Result<(StatusCode, Json<Value>)> {
    let uid = customer_id(&s.db, &headers).await?;
    if !(1..=5).contains(&v.rating) || v.body.trim().len() < 10 || v.body.len() > 2000 {
        return Err(bad(
            "Đánh giá cần 1–5 sao và nội dung từ 10 đến 2000 ký tự.",
        ));
    };
    let item=sqlx::query("SELECT oi.id,oi.variant_id,oi.product_name,oi.order_id FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE oi.id=? AND o.user_id=? AND o.status='completed'").bind(v.order_item_id).bind(uid).fetch_optional(&s.db).await.map_err(internal)?.ok_or_else(||bad("Chỉ được đánh giá sản phẩm từ đơn hàng đã hoàn tất của bạn."))?;
    let exists =
        sqlx::query("SELECT id FROM product_reviews WHERE user_id=? AND order_item_id=? LIMIT 1")
            .bind(uid)
            .bind(v.order_item_id)
            .fetch_optional(&s.db)
            .await
            .map_err(internal)?;
    if exists.is_some() {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "review_exists",
            "Bạn đã đánh giá sản phẩm này.".into(),
        ));
    };
    let product: u64 = sqlx::query("SELECT product_id FROM product_variants WHERE id=?")
        .bind(item.get::<u64, _>("variant_id"))
        .fetch_one(&s.db)
        .await
        .map_err(internal)?
        .get("product_id");
    let id=sqlx::query("INSERT INTO product_reviews(user_id,product_id,order_item_id,rating,body,status,created_at,updated_at) VALUES(?,?,?,?,?,'pending',NOW(),NOW())").bind(uid).bind(product).bind(v.order_item_id).bind(v.rating).bind(v.body.trim()).execute(&s.db).await.map_err(internal)?.last_insert_id();
    Ok((
        StatusCode::CREATED,
        Json(json!({"data":{"id":id,"status":"pending"}})),
    ))
}

async fn admin_update(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path((resource, id)): axum::extract::Path<(String, String)>,
    Json(v): Json<Value>,
) -> Result<Json<Value>> {
    let object_id = id
        .parse::<u64>()
        .map_err(|_| bad("Mã bản ghi không hợp lệ."))?;
    let permission = match resource.as_str() {
        "products" => "products.update",
        "categories" => "categories.manage",
        "brands" => "brands.manage",
        "suppliers" => "suppliers.manage",
        "users" => "users.manage",
        "roles" | "permissions" => "roles.manage",
        "orders" => "orders.update",
        "payments" => {
            if v.get("status").and_then(Value::as_str) == Some("refunded") {
                "payments.refund"
            } else {
                "payments.confirm"
            }
        }
        "inventory" => "inventory.adjust",
        "imports" => "imports.receive",
        "imei" => "imei.manage",
        "promotions" => "promotions.manage",
        "warranties" => "warranties.manage",
        "returns" => "returns.manage",
        "reviews" => "reviews.moderate",
        "settings" => "settings.manage",
        _ => return Err(bad("Không thể cập nhật phân hệ này.")),
    };
    let actor = authorize(&s.db, &headers, permission).await?;
    if resource == "orders" && v.get("status").and_then(Value::as_str) == Some("cancelled") {
        authorize(&s.db, &headers, "orders.cancel").await?;
    }
    let mut tx = s.db.begin().await.map_err(internal)?;
    match resource.as_str() {
        "orders" => {
            let target = str_value(&v, "status")?;
            if !matches!(
                target,
                "confirmed" | "processing" | "shipped" | "completed" | "cancelled"
            ) {
                return Err(bad("Trạng thái đơn hàng không hợp lệ."));
            };
            order_transition_tx(&mut tx, object_id, target, Some(actor), None, None).await?;
        }
        "imports" => {
            let action = str_value(&v, "action")?;
            if action == "receive" {
                receive_purchase_tx(&mut tx, object_id, actor).await?
            } else if action == "cancel" {
                let row = sqlx::query("SELECT status FROM purchase_orders WHERE id=? FOR UPDATE")
                    .bind(object_id)
                    .fetch_optional(&mut *tx)
                    .await
                    .map_err(internal)?
                    .ok_or_else(|| bad("Phiếu nhập không tồn tại."))?;
                if row.get::<String, _>("status") != "draft" {
                    return Err(AppErr(
                        StatusCode::CONFLICT,
                        "already_processed",
                        "Chỉ có thể hủy phiếu nhập đang chờ.".into(),
                    ));
                };
                sqlx::query(
                    "UPDATE purchase_orders SET status='cancelled',updated_at=NOW() WHERE id=?",
                )
                .bind(object_id)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            } else {
                return Err(bad("Thao tác phiếu nhập không hợp lệ."));
            }
        }
        "inventory" => {
            let absolute =
                v.get("on_hand")
                    .and_then(Value::as_i64)
                    .filter(|x| *x >= 0 && *x <= i32::MAX as i64)
                    .ok_or_else(|| bad("Số lượng thực tế không hợp lệ."))? as i32;
            let reason = str_value(&v, "reason")?;
            let row = sqlx::query(
                "SELECT on_hand,reserved FROM inventories WHERE variant_id=? FOR UPDATE",
            )
            .bind(object_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .ok_or_else(|| bad("Biến thể không có tồn kho."))?;
            let before: i32 = row.get("on_hand");
            let reserved: i32 = row.get("reserved");
            let delta = absolute - before;
            if absolute < reserved {
                return Err(bad("Tồn kho thực tế không thể nhỏ hơn số lượng đã giữ."));
            };
            sqlx::query("UPDATE inventories SET on_hand=?,updated_at=NOW() WHERE variant_id=?")
                .bind(absolute)
                .bind(object_id)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            sqlx::query("INSERT INTO inventory_transactions(variant_id,user_id,quantity_delta,balance_after,reason,created_at,updated_at) VALUES(?,?,?,?,?,NOW(),NOW())").bind(object_id).bind(actor).bind(delta).bind(absolute-reserved).bind(reason).execute(&mut *tx).await.map_err(internal)?;
        }
        "payments" => {
            let target = str_value(&v, "status")?;
            let row = sqlx::query("SELECT status,method,order_id,(expires_at IS NULL OR expires_at>NOW()) AS not_expired FROM payments WHERE id=? FOR UPDATE")
                .bind(object_id)
                .fetch_optional(&mut *tx)
                .await
                .map_err(internal)?
                .ok_or_else(|| bad("Giao dịch thanh toán không tồn tại."))?;
            let current: String = row.get("status");
            let method: String = row.get("method");
            let order_id: u64 = row.get("order_id");
            let not_expired: bool = row.get("not_expired");
            let reference = v
                .get("reference")
                .and_then(Value::as_str)
                .map(str::trim)
                .filter(|value| !value.is_empty());
            let next = match (current.as_str(), target) {
                ("awaiting_confirmation" | "pending", "paid") if method != "cod" => "paid",
                ("refund_pending", "refunded") => "refunded",
                _ => {
                    return Err(AppErr(
                        StatusCode::CONFLICT,
                        "invalid_payment_transition",
                        "Trạng thái thanh toán không thể chuyển như yêu cầu.".into(),
                    ))
                }
            };
            if next == "paid" && reference.is_none() {
                return Err(bad("Cần mã tham chiếu để xác nhận giao dịch."));
            }
            if next == "paid" && !not_expired {
                return Err(AppErr(StatusCode::CONFLICT, "payment_expired", "Mã QR đã hết hạn; đơn hàng sẽ được hủy tự động.".into()));
            }
            sqlx::query("UPDATE payments SET status=?,reference=COALESCE(?,reference),updated_at=NOW() WHERE id=?")
                .bind(next)
                .bind(reference)
                .bind(object_id)
                .execute(&mut *tx)
                .await
                .map_err(duplicate_error)?;
            if next == "paid" {
                let order_status: String = sqlx::query("SELECT status FROM orders WHERE id=? FOR UPDATE")
                    .bind(order_id)
                    .fetch_one(&mut *tx)
                    .await
                    .map_err(internal)?
                    .get("status");
                if order_status == "pending" {
                    order_transition_tx(&mut tx, order_id, "confirmed", Some(actor), Some("Thanh toán đã được xác nhận."), Some("status_confirmed")).await?;
                } else {
                    return Err(AppErr(StatusCode::CONFLICT, "order_not_payable", "Đơn hàng không còn ở trạng thái chờ xác nhận.".into()));
                }
            }
            if next == "refunded" {
                let order = sqlx::query("SELECT o.number,o.total,o.recipient,u.email FROM orders o LEFT JOIN users u ON u.id=o.user_id WHERE o.id=?")
                    .bind(order_id)
                    .fetch_one(&mut *tx)
                    .await
                    .map_err(internal)?;
                let number: String = order.get("number");
                let recipient: Option<String> = order.get("email");
                let dedupe_key = format!("order:{number}:status_refunded");
                let payload = json!({"event":"status_refunded","number":number,"status":"refunded","recipient":order.get::<String,_>("recipient"),"total":order.get::<i64,_>("total")});
                enqueue_mail_tx(&mut tx, recipient.as_deref(), &dedupe_key, payload).await?;
            }
            sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,created_at,updated_at) VALUES(?,?, 'payments',?,NOW(),NOW())").bind(actor).bind(format!("payments.{next}")).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
        }
        "reviews" => {
            let target = str_value(&v, "status")?;
            if !matches!(target, "approved" | "rejected") {
                return Err(bad("Đánh giá chỉ có thể được duyệt hoặc từ chối."));
            };
            let result=sqlx::query("UPDATE product_reviews SET status=?,updated_at=NOW() WHERE id=? AND status='pending'").bind(target).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
            if result.rows_affected() == 0 {
                return Err(AppErr(
                    StatusCode::CONFLICT,
                    "already_processed",
                    "Đánh giá không tồn tại hoặc đã được xử lý.".into(),
                ));
            }
        }
        "returns" => {
            let target = str_value(&v, "status")?;
            let row =
                sqlx::query("SELECT order_id,status FROM return_requests WHERE id=? FOR UPDATE")
                    .bind(object_id)
                    .fetch_optional(&mut *tx)
                    .await
                    .map_err(internal)?
                    .ok_or_else(|| bad("Yêu cầu đổi trả không tồn tại."))?;
            let current: String = row.get("status");
            let valid = matches!(
                (current.as_str(), target),
                ("requested", "approved" | "rejected")
                    | ("approved", "received")
                    | ("received", "refunded")
            );
            if !valid {
                return Err(AppErr(
                    StatusCode::CONFLICT,
                    "invalid_transition",
                    "Không thể chuyển yêu cầu đổi trả sang trạng thái này.".into(),
                ));
            };
            let order: u64 = row.get("order_id");
            if target == "received" {
                let items=sqlx::query("SELECT variant_id,quantity FROM order_items WHERE order_id=? AND variant_id IS NOT NULL FOR UPDATE").bind(order).fetch_all(&mut *tx).await.map_err(internal)?;
                for item in items {
                    let variant: u64 = item.get("variant_id");
                    let qty: i32 = item.get("quantity");
                    let inventory = sqlx::query(
                        "SELECT on_hand,reserved FROM inventories WHERE variant_id=? FOR UPDATE",
                    )
                    .bind(variant)
                    .fetch_one(&mut *tx)
                    .await
                    .map_err(internal)?;
                    let balance: i32 = inventory.get("on_hand");
                    let reserved: i32 = inventory.get("reserved");
                    let after = balance
                        .checked_add(qty)
                        .ok_or_else(|| bad("Tồn kho vượt giới hạn."))?;
                    sqlx::query(
                        "UPDATE inventories SET on_hand=?,updated_at=NOW() WHERE variant_id=?",
                    )
                    .bind(after)
                    .bind(variant)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
                    sqlx::query("INSERT INTO inventory_transactions(variant_id,user_id,quantity_delta,balance_after,reason,reference,created_at,updated_at) VALUES(?,?,?,?, 'return_received',?,NOW(),NOW())").bind(variant).bind(actor).bind(qty).bind(after-reserved).bind(object_id.to_string()).execute(&mut *tx).await.map_err(internal)?;
                }
            };
            if target == "refunded" {
                sqlx::query("UPDATE payments SET status='refunded',updated_at=NOW() WHERE order_id=? AND status='refund_pending'").bind(order).execute(&mut *tx).await.map_err(internal)?;
            };
            sqlx::query("UPDATE return_requests SET status=?,updated_at=NOW() WHERE id=?")
                .bind(target)
                .bind(object_id)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
        }
        "warranties" => {
            let target = str_value(&v, "status")?;
            if !matches!(target, "active" | "in_progress" | "resolved" | "rejected") {
                return Err(bad("Trạng thái bảo hành không hợp lệ."));
            };
            let result=sqlx::query("UPDATE warranties SET status=?,updated_at=NOW() WHERE id=? AND status IN ('active','in_progress')").bind(target).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
            if result.rows_affected() == 0 {
                return Err(AppErr(
                    StatusCode::CONFLICT,
                    "already_processed",
                    "Yêu cầu bảo hành không còn được xử lý.".into(),
                ));
            }
        }
        "imei" => {
            let target = str_value(&v, "status")?;
            if !matches!(target, "in_stock" | "sold" | "returned" | "warranty") {
                return Err(bad("Trạng thái IMEI không hợp lệ."));
            };
            sqlx::query("UPDATE imeis SET status=?,updated_at=NOW() WHERE id=?")
                .bind(target)
                .bind(object_id)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
        }
        "products" => {
            let row=sqlx::query("SELECT name,brand_id,category_id,slug,description,image_url,price,cost,ram,storage,screen,cpu,battery FROM products WHERE id=? AND deleted_at IS NULL FOR UPDATE").bind(object_id).fetch_optional(&mut *tx).await.map_err(internal)?.ok_or_else(||bad("Sản phẩm không tồn tại."))?;
            let name = v
                .get("name")
                .and_then(Value::as_str)
                .unwrap_or_else(|| row.get("name"));
            let brand = v
                .get("brand_id")
                .and_then(Value::as_u64)
                .unwrap_or_else(|| row.get("brand_id"));
            let category = v
                .get("category_id")
                .and_then(Value::as_u64)
                .or_else(|| row.get("category_id"));
            let price = v
                .get("price")
                .and_then(Value::as_i64)
                .unwrap_or_else(|| row.get("price"));
            if price <= 0 {
                return Err(bad("Giá bán phải lớn hơn 0."));
            };
            let image = if v.get("image_url").is_some() {
                safe_image_url(v.get("image_url"))?
            } else {
                row.get("image_url")
            };
            sqlx::query("UPDATE products SET name=?,brand_id=?,category_id=?,slug=?,description=?,image_url=?,price=?,ram=?,storage=?,screen=?,cpu=?,battery=?,is_active=COALESCE(?,is_active),updated_at=NOW() WHERE id=?").bind(name).bind(brand).bind(category).bind(v.get("slug").and_then(Value::as_str).map(slug).unwrap_or_else(||row.get("slug"))).bind(v.get("description").and_then(Value::as_str).or_else(||row.get("description"))).bind(image).bind(price).bind(v.get("ram").and_then(Value::as_str).or_else(||row.get("ram"))).bind(v.get("storage").and_then(Value::as_str).or_else(||row.get("storage"))).bind(v.get("screen").and_then(Value::as_str).or_else(||row.get("screen"))).bind(v.get("cpu").and_then(Value::as_str).or_else(||row.get("cpu"))).bind(v.get("battery").and_then(Value::as_str).or_else(||row.get("battery"))).bind(v.get("active").and_then(Value::as_bool)).bind(object_id).execute(&mut *tx).await.map_err(duplicate_error)?;
            if let Some(p) = v.get("price").and_then(Value::as_i64) {
                sqlx::query(
                    "UPDATE product_variants SET price=?,updated_at=NOW() WHERE product_id=?",
                )
                .bind(p)
                .bind(object_id)
                .execute(&mut *tx)
                .await
                .map_err(internal)?;
            }
        }
        "categories" => {
            let name = v.get("name").and_then(Value::as_str);
            let active = v.get("active").and_then(Value::as_bool);
            if name.is_none() && active.is_none() {
                return Err(bad("Không có trường nào để cập nhật."));
            };
            sqlx::query("UPDATE categories SET name=COALESCE(?,name),slug=COALESCE(?,slug),is_active=COALESCE(?,is_active),updated_at=NOW() WHERE id=?").bind(name).bind(v.get("slug").and_then(Value::as_str).map(slug)).bind(active).bind(object_id).execute(&mut *tx).await.map_err(duplicate_error)?;
        }
        "brands" => {
            let name = v.get("name").and_then(Value::as_str);
            let active = v.get("active").and_then(Value::as_bool);
            if name.is_none() && active.is_none() {
                return Err(bad("Không có trường nào để cập nhật."));
            };
            sqlx::query("UPDATE brands SET name=COALESCE(?,name),slug=COALESCE(?,slug),is_active=COALESCE(?,is_active),updated_at=NOW() WHERE id=?").bind(name).bind(v.get("slug").and_then(Value::as_str).map(slug)).bind(active).bind(object_id).execute(&mut *tx).await.map_err(duplicate_error)?;
        }
        "suppliers" => {
            sqlx::query("UPDATE suppliers SET name=COALESCE(?,name),phone=COALESCE(?,phone),email=COALESCE(?,email),address=COALESCE(?,address),is_active=COALESCE(?,is_active),updated_at=NOW() WHERE id=?").bind(v.get("name").and_then(Value::as_str)).bind(v.get("phone").and_then(Value::as_str)).bind(v.get("email").and_then(Value::as_str)).bind(v.get("address").and_then(Value::as_str)).bind(v.get("active").and_then(Value::as_bool)).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
        }
        "promotions" => {
            let percent = v
                .get("percent_off")
                .and_then(Value::as_u64)
                .filter(|x| (1..=100).contains(x));
            let minimum = v
                .get("min_subtotal")
                .and_then(Value::as_i64)
                .filter(|x| *x >= 0);
            sqlx::query("UPDATE promotions SET code=COALESCE(?,code),percent_off=COALESCE(?,percent_off),min_subtotal=COALESCE(?,min_subtotal),starts_at=COALESCE(?,starts_at),ends_at=COALESCE(?,ends_at),is_active=COALESCE(?,is_active),updated_at=NOW() WHERE id=?").bind(v.get("code").and_then(Value::as_str).map(str::to_ascii_uppercase)).bind(percent).bind(minimum).bind(v.get("starts_at").and_then(Value::as_str)).bind(v.get("ends_at").and_then(Value::as_str)).bind(v.get("active").and_then(Value::as_bool)).bind(object_id).execute(&mut *tx).await.map_err(duplicate_error)?;
        }
        "users" => {
            let current_role:Option<String>=sqlx::query("SELECT r.name FROM user_roles ur JOIN roles r ON r.id=ur.role_id WHERE ur.user_id=? ORDER BY r.id LIMIT 1").bind(object_id).fetch_optional(&mut *tx).await.map_err(internal)?.map(|row|row.get("name"));
            let is_administrator=current_role.as_deref()==Some("administrator");
            let name=v.get("name").and_then(Value::as_str).map(str::trim);
            let email=v.get("email").and_then(Value::as_str).map(|s|s.trim().to_ascii_lowercase());
            if name.is_some_and(|x| x.is_empty() || x.len()>255) || email.as_ref().is_some_and(|x| !x.contains('@') || x.len()>255) {
                return Err(bad("Họ tên hoặc email chưa hợp lệ."));
            }
            if name.is_some() || email.is_some() {
                sqlx::query("UPDATE users SET name=COALESCE(?,name),email=COALESCE(?,email),updated_at=NOW() WHERE id=? AND deleted_at IS NULL")
                    .bind(name).bind(email.as_deref()).bind(object_id).execute(&mut *tx).await.map_err(duplicate_error)?;
            }
            if let Some(password)=v.get("password").and_then(Value::as_str) {
                if password.len()<12 || password.len()>200 { return Err(bad("Mật khẩu mới cần từ 12 đến 200 ký tự.")); }
                let hash=Argon2::default().hash_password(password.as_bytes(),&SaltString::generate(&mut OsRng)).map_err(internal)?.to_string();
                sqlx::query("UPDATE users SET password=?,updated_at=NOW() WHERE id=?").bind(hash).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
                sqlx::query("UPDATE auth_sessions SET revoked_at=NOW(),updated_at=NOW() WHERE user_id=? AND revoked_at IS NULL").bind(object_id).execute(&mut *tx).await.map_err(internal)?;
            }
            if let Some(active) = v.get("active").and_then(Value::as_bool) {
                if !active && is_administrator {
                    let admin_count:i64=sqlx::query("SELECT COUNT(*) count FROM user_roles ur JOIN roles r ON r.id=ur.role_id JOIN users u ON u.id=ur.user_id WHERE r.name='administrator' AND u.is_active=1 AND u.deleted_at IS NULL").fetch_one(&mut *tx).await.map_err(internal)?.get("count");
                    if admin_count<=1 { return Err(bad("Không thể vô hiệu hóa quản trị viên cuối cùng.")); }
                }
                sqlx::query("UPDATE users SET is_active=?,updated_at=NOW() WHERE id=? AND deleted_at IS NULL").bind(active).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
                if !active {
                    sqlx::query("UPDATE auth_sessions SET revoked_at=NOW(),updated_at=NOW() WHERE user_id=? AND revoked_at IS NULL").bind(object_id).execute(&mut *tx).await.map_err(internal)?;
                }
            }
            if let Some(role) = v.get("role").and_then(Value::as_str) {
                if role == "customer" || (role == "administrator" && !is_administrator) {
                    return Err(bad("Không thể gán vai trò này."));
                };
                if is_administrator && role != "administrator" {
                    let admin_count:i64=sqlx::query("SELECT COUNT(*) count FROM user_roles ur JOIN roles r ON r.id=ur.role_id JOIN users u ON u.id=ur.user_id WHERE r.name='administrator' AND u.is_active=1 AND u.deleted_at IS NULL").fetch_one(&mut *tx).await.map_err(internal)?.get("count");
                    if admin_count<=1 { return Err(bad("Không thể hạ quyền quản trị viên cuối cùng.")); }
                }
                let role_id = sqlx::query("SELECT id FROM roles WHERE name=? AND is_active=1")
                    .bind(role)
                    .fetch_optional(&mut *tx)
                    .await
                    .map_err(internal)?
                    .ok_or_else(|| bad("Vai trò không tồn tại hoặc đã tắt."))?
                    .get::<u64, _>("id");
                sqlx::query("DELETE FROM user_roles WHERE user_id=?")
                    .bind(object_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
                sqlx::query("INSERT INTO user_roles(user_id,role_id) VALUES(?,?)")
                    .bind(object_id)
                    .bind(role_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
                sqlx::query("UPDATE auth_sessions SET revoked_at=NOW(),updated_at=NOW() WHERE user_id=? AND revoked_at IS NULL").bind(object_id).execute(&mut *tx).await.map_err(internal)?;
            }
        }
        "roles" => {
            let row = sqlx::query("SELECT name FROM roles WHERE id=? FOR UPDATE")
                .bind(object_id)
                .fetch_optional(&mut *tx)
                .await
                .map_err(internal)?
                .ok_or_else(|| bad("Vai trò không tồn tại."))?;
            let name: String = row.get("name");
            if matches!(name.as_str(), "administrator" | "customer") {
                return Err(bad("Không thể sửa vai trò hệ thống này."));
            };
            if let Some(label) = v.get("label").and_then(Value::as_str) {
                sqlx::query("UPDATE roles SET label=?,updated_at=NOW() WHERE id=?")
                    .bind(label)
                    .bind(object_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
            };
            if let Some(active) = v.get("active").and_then(Value::as_bool) {
                if !active {
                    let assigned: bool = sqlx::query(
                        "SELECT EXISTS(SELECT 1 FROM user_roles WHERE role_id=?) assigned",
                    )
                    .bind(object_id)
                    .fetch_one(&mut *tx)
                    .await
                    .map_err(internal)?
                    .get("assigned");
                    if assigned {
                        return Err(AppErr(
                            StatusCode::CONFLICT,
                            "role_in_use",
                            "Không thể tắt vai trò đang được gán cho nhân viên.".into(),
                        ));
                    }
                }
                sqlx::query("UPDATE roles SET is_active=?,updated_at=NOW() WHERE id=?")
                    .bind(active)
                    .bind(object_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
            };
            if let Some(names) = v.get("permissions").and_then(Value::as_array) {
                if names.len() > 100 {
                    return Err(bad("Vai trò có quá nhiều quyền."));
                };
                sqlx::query("DELETE FROM role_permissions WHERE role_id=?")
                    .bind(object_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
                for name in names {
                    let permission = name
                        .as_str()
                        .ok_or_else(|| bad("Tên quyền không hợp lệ."))?;
                    let row =
                        sqlx::query("SELECT id FROM permissions WHERE name=? AND is_active=1")
                            .bind(permission)
                            .fetch_optional(&mut *tx)
                            .await
                            .map_err(internal)?
                            .ok_or_else(|| bad("Một quyền không tồn tại hoặc đã tắt."))?;
                    sqlx::query("INSERT INTO role_permissions(role_id,permission_id) VALUES(?,?)")
                        .bind(object_id)
                        .bind(row.get::<u64, _>("id"))
                        .execute(&mut *tx)
                        .await
                        .map_err(internal)?;
                }
            }
        }
        "permissions" => {
            let row = sqlx::query("SELECT name FROM permissions WHERE id=?")
                .bind(object_id)
                .fetch_optional(&mut *tx)
                .await
                .map_err(internal)?
                .ok_or_else(|| bad("Quyền không tồn tại."))?;
            let name: String = row.get("name");
            if let Some(label) = v.get("label").and_then(Value::as_str) {
                sqlx::query("UPDATE permissions SET label=?,updated_at=NOW() WHERE id=?")
                    .bind(label)
                    .bind(object_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
            };
            if let Some(active) = v.get("active").and_then(Value::as_bool) {
                if !active && name == "roles.manage" {
                    return Err(bad("Không thể tắt quyền quản lý vai trò."));
                };
                sqlx::query("UPDATE permissions SET is_active=?,updated_at=NOW() WHERE id=?")
                    .bind(active)
                    .bind(object_id)
                    .execute(&mut *tx)
                    .await
                    .map_err(internal)?;
            }
        }
        "settings" => {
            let key = str_value(&v, "key")?;
            let val = v
                .get("value")
                .map(Value::to_string)
                .unwrap_or_else(|| "null".into());
            sqlx::query("INSERT INTO settings(`key`,value,created_at,updated_at) VALUES(?,?,NOW(),NOW()) ON DUPLICATE KEY UPDATE value=VALUES(value),updated_at=NOW()").bind(key).bind(val).execute(&mut *tx).await.map_err(internal)?;
        }
        _ => return Err(bad("Không thể cập nhật phân hệ này.")),
    }
    sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,metadata,created_at,updated_at) VALUES(?,?,?, ?,JSON_OBJECT('resource_id',?),NOW(),NOW())").bind(actor).bind(format!("{}.updated",resource)).bind(resource.as_str()).bind(object_id).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"data":{"id":object_id,"updated":true}})))
}

async fn admin_delete(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path((resource, id)): axum::extract::Path<(String, String)>,
) -> Result<Json<Value>> {
    let object_id = id
        .parse::<u64>()
        .map_err(|_| bad("Mã bản ghi không hợp lệ."))?;
    let (permission, table, column) = match resource.as_str() {
        "products" => ("products.delete", "products", "is_active"),
        "categories" => ("categories.manage", "categories", "is_active"),
        "brands" => ("brands.manage", "brands", "is_active"),
        "suppliers" => ("suppliers.manage", "suppliers", "is_active"),
        "promotions" => ("promotions.manage", "promotions", "is_active"),
        "users" => ("users.manage", "users", "is_active"),
        "customers" => ("customers.read", "users", "is_active"),
        "roles" => ("roles.manage", "roles", "is_active"),
        "permissions" => ("roles.manage", "permissions", "is_active"),
        _ => return Err(bad("Phân hệ này không hỗ trợ lưu trữ bản ghi.")),
    };
    let actor = authorize(&s.db, &headers, permission).await?;
    let mut tx = s.db.begin().await.map_err(internal)?;
    if resource == "users" || resource == "customers" {
        let is_admin:bool=sqlx::query("SELECT EXISTS(SELECT 1 FROM user_roles ur JOIN roles r ON r.id=ur.role_id WHERE ur.user_id=? AND r.name='administrator') administrator").bind(object_id).fetch_one(&mut *tx).await.map_err(internal)?.get("administrator");
        if is_admin {
            return Err(bad("Không thể lưu trữ tài khoản quản trị viên."));
        }
    }
    if resource == "roles" {
        let row = sqlx::query("SELECT name FROM roles WHERE id=? FOR UPDATE")
            .bind(object_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .ok_or_else(|| bad("Vai trò không tồn tại."))?;
        let name: String = row.get("name");
        if matches!(name.as_str(), "administrator" | "customer") {
            return Err(bad("Không thể tắt vai trò hệ thống."));
        };
        let assigned: bool =
            sqlx::query("SELECT EXISTS(SELECT 1 FROM user_roles WHERE role_id=?) assigned")
                .bind(object_id)
                .fetch_one(&mut *tx)
                .await
                .map_err(internal)?
                .get("assigned");
        if assigned {
            return Err(AppErr(
                StatusCode::CONFLICT,
                "role_in_use",
                "Không thể tắt vai trò đang được gán.".into(),
            ));
        }
    }
    if resource == "permissions" {
        let row = sqlx::query("SELECT name FROM permissions WHERE id=?")
            .bind(object_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .ok_or_else(|| bad("Quyền không tồn tại."))?;
        if row.get::<String, _>("name") == "roles.manage" {
            return Err(bad("Không thể tắt quyền quản lý vai trò."));
        }
    }
    let sql = format!("UPDATE {table} SET {column}=0,updated_at=NOW() WHERE id=?");
    let changed = sqlx::query(&sql)
        .bind(object_id)
        .execute(&mut *tx)
        .await
        .map_err(internal)?
        .rows_affected();
    if changed == 0 {
        return Err(AppErr(
            StatusCode::NOT_FOUND,
            "not_found",
            "Không tìm thấy bản ghi.".into(),
        ));
    }
    if resource == "users" || resource == "customers" {
        sqlx::query("UPDATE users SET deleted_at=NOW(),updated_at=NOW() WHERE id=?")
            .bind(object_id)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        sqlx::query("UPDATE auth_sessions SET revoked_at=NOW(),updated_at=NOW() WHERE user_id=? AND revoked_at IS NULL").bind(object_id).execute(&mut *tx).await.map_err(internal)?;
    }
    sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,created_at,updated_at) VALUES(?,?,?, ?,NOW(),NOW())").bind(actor).bind(format!("{}.archived",resource)).bind(resource.as_str()).bind(object_id).execute(&mut *tx).await.map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok(Json(json!({"data":{"id":object_id,"archived":true}})))
}

async fn cart_rows(db: &MySqlPool, uid: u64) -> Result<Vec<Value>> {
    let rows=sqlx::query("SELECT v.id variant_id,v.sku,v.color,v.storage,v.price,p.id product_id,p.name,p.image_url,p.brand_id,i.on_hand-i.reserved stock,ci.quantity FROM carts c JOIN cart_items ci ON ci.cart_id=c.id JOIN product_variants v ON v.id=ci.variant_id JOIN products p ON p.id=v.product_id JOIN inventories i ON i.variant_id=v.id WHERE c.user_id=? AND p.is_active=1 AND v.is_active=1 ORDER BY ci.id").bind(uid).fetch_all(db).await.map_err(internal)?;
    Ok(rows.into_iter().map(|r|json!({"variant_id":r.get::<u64,_>("variant_id"),"product_id":r.get::<u64,_>("product_id"),"sku":r.get::<String,_>("sku"),"name":r.get::<String,_>("name"),"image":r.get::<Option<String>,_>("image_url"),"color":r.get::<String,_>("color"),"storage":r.get::<String,_>("storage"),"price":r.get::<i64,_>("price"),"stock":r.get::<i32,_>("stock"),"quantity":r.get::<i32,_>("quantity")})).collect())
}
async fn get_cart(State(s): State<App>, headers: HeaderMap) -> Result<Json<Value>> {
    let uid = customer_id(&s.db, &headers).await?;
    Ok(Json(json!({"data":cart_rows(&s.db,uid).await?})))
}
#[derive(Deserialize)]
struct CartInput {
    variant_id: u64,
    quantity: i32,
}
async fn add_cart(
    State(s): State<App>,
    headers: HeaderMap,
    Json(v): Json<CartInput>,
) -> Result<(StatusCode, Json<Value>)> {
    let uid = customer_id(&s.db, &headers).await?;
    if !(1..=20).contains(&v.quantity) {
        return Err(bad("Số lượng không hợp lệ."));
    };
    let mut tx = s.db.begin().await.map_err(internal)?;
    let row=sqlx::query("SELECT i.on_hand-i.reserved stock FROM product_variants v JOIN products p ON p.id=v.product_id JOIN inventories i ON i.variant_id=v.id WHERE v.id=? AND v.is_active=1 AND p.is_active=1 FOR UPDATE").bind(v.variant_id).fetch_optional(&mut *tx).await.map_err(internal)?.ok_or_else(||bad("Sản phẩm không còn được bán."))?;
    let stock: i32 = row.get("stock");
    sqlx::query("INSERT INTO carts(user_id,created_at,updated_at) SELECT ?,NOW(),NOW() WHERE NOT EXISTS(SELECT 1 FROM carts WHERE user_id=?)").bind(uid).bind(uid).execute(&mut *tx).await.map_err(internal)?;
    let cart_id: u64 =
        sqlx::query("SELECT id FROM carts WHERE user_id=? ORDER BY id DESC LIMIT 1 FOR UPDATE")
            .bind(uid)
            .fetch_one(&mut *tx)
            .await
            .map_err(internal)?
            .get("id");
    let current: Option<i32> =
        sqlx::query("SELECT quantity FROM cart_items WHERE cart_id=? AND variant_id=? FOR UPDATE")
            .bind(cart_id)
            .bind(v.variant_id)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .map(|r| r.get("quantity"));
    if current.unwrap_or(0) + v.quantity > stock {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "stock_unavailable",
            "Số lượng vượt tồn kho khả dụng.".into(),
        ));
    };
    sqlx::query("INSERT INTO cart_items(cart_id,variant_id,quantity,created_at,updated_at) VALUES(?,?,?,NOW(),NOW()) ON DUPLICATE KEY UPDATE quantity=quantity+VALUES(quantity),updated_at=NOW()").bind(cart_id).bind(v.variant_id).bind(v.quantity).execute(&mut *tx).await.map_err(internal)?;
    tx.commit().await.map_err(internal)?;
    Ok((
        StatusCode::CREATED,
        Json(json!({"data":cart_rows(&s.db,uid).await?})),
    ))
}
async fn set_cart(
    State(s): State<App>,
    headers: HeaderMap,
    axum::extract::Path(variant): axum::extract::Path<u64>,
    Json(v): Json<CartInput>,
) -> Result<Json<Value>> {
    let uid = customer_id(&s.db, &headers).await?;
    if v.variant_id != variant || !(0..=20).contains(&v.quantity) {
        return Err(bad("Số lượng không hợp lệ."));
    };
    let row=sqlx::query("SELECT c.id cart_id,i.on_hand-i.reserved stock FROM carts c JOIN cart_items ci ON ci.cart_id=c.id JOIN inventories i ON i.variant_id=ci.variant_id WHERE c.user_id=? AND ci.variant_id=?").bind(uid).bind(variant).fetch_optional(&s.db).await.map_err(internal)?.ok_or_else(||bad("Mặt hàng không có trong giỏ."))?;
    if v.quantity > row.get::<i32, _>("stock") {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "stock_unavailable",
            "Số lượng vượt tồn kho khả dụng.".into(),
        ));
    };
    if v.quantity == 0 {
        sqlx::query("DELETE FROM cart_items WHERE cart_id=? AND variant_id=?")
            .bind(row.get::<u64, _>("cart_id"))
            .bind(variant)
            .execute(&s.db)
            .await
            .map_err(internal)?
    } else {
        sqlx::query(
            "UPDATE cart_items SET quantity=?,updated_at=NOW() WHERE cart_id=? AND variant_id=?",
        )
        .bind(v.quantity)
        .bind(row.get::<u64, _>("cart_id"))
        .bind(variant)
        .execute(&s.db)
        .await
        .map_err(internal)?
    };
    Ok(Json(json!({"data":cart_rows(&s.db,uid).await?})))
}

#[derive(Deserialize)]
struct ItemIn {
    variant_id: u64,
    quantity: i32,
}
#[derive(Deserialize)]
struct Checkout {
    recipient: String,
    phone: String,
    shipping_address: String,
    payment_method: String,
    items: Vec<ItemIn>,
    promotion_code: Option<String>,
    idempotency_key: String,
}
async fn order(
    tx: &mut Transaction<'_, MySql>,
    order_id: u64,
    sku: &str,
    name: &str,
    color: &str,
    storage: &str,
    variant_id: u64,
    qty: i32,
    price: i64,
    cost: i64,
) -> Result<()> {
    sqlx::query("INSERT INTO order_items(order_id,variant_id,product_name,sku,color,storage,quantity,unit_price,unit_cost,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,NOW(),NOW())").bind(order_id).bind(variant_id).bind(name).bind(sku).bind(color).bind(storage).bind(qty).bind(price).bind(cost).execute(&mut **tx).await.map_err(internal)?;
    sqlx::query("UPDATE inventories SET on_hand=on_hand-?,updated_at=NOW() WHERE variant_id=? AND on_hand-reserved>=?").bind(qty).bind(variant_id).bind(qty).execute(&mut **tx).await.map_err(internal)?;
    sqlx::query("INSERT INTO inventory_transactions(variant_id,quantity_delta,balance_after,reason,reference,created_at,updated_at) SELECT ?,?,on_hand-reserved,'order',?,NOW(),NOW() FROM inventories WHERE variant_id=?").bind(variant_id).bind(-qty).bind(order_id.to_string()).bind(variant_id).execute(&mut **tx).await.map_err(internal)?;
    Ok(())
}
async fn checkout(
    State(s): State<App>,
    headers: HeaderMap,
    Json(v): Json<Checkout>,
) -> Result<(StatusCode, Json<Value>)> {
    let uid = customer_id(&s.db, &headers).await?;
    if v.items.len() > 30
        || !matches!(v.payment_method.as_str(), "cod" | "bank_transfer" | "qr")
        || v.idempotency_key.len() < 16
    {
        return Err(bad("Thông tin đặt hàng chưa hợp lệ."));
    }
    if v.payment_method != "cod" && qr_account_config().is_none() {
        return Err(AppErr(StatusCode::SERVICE_UNAVAILABLE, "qr_not_configured", "Chưa cấu hình tài khoản nhận chuyển khoản VietQR.".into()));
    }
    if let Some(old) =
        sqlx::query("SELECT id,number,status,total FROM orders WHERE idempotency_key=?")
            .bind(&v.idempotency_key)
            .fetch_optional(&s.db)
            .await
            .map_err(internal)?
    {
        let payment = sqlx::query("SELECT method,status,amount,DATE_FORMAT(expires_at,'%Y-%m-%dT%H:%i:%s') AS expires_at,COALESCE(GREATEST(TIMESTAMPDIFF(SECOND,NOW(),expires_at),0),0) AS expires_in_seconds,(expires_at IS NULL OR expires_at>NOW()) AS not_expired FROM payments WHERE order_id=? ORDER BY id DESC LIMIT 1")
            .bind(old.get::<u64, _>("id"))
            .fetch_optional(&s.db)
            .await
            .map_err(internal)?;
        let payment_details = if let Some(payment) = payment {
            let status: String = payment.get("status");
            let expires_at: Option<String> = payment.get("expires_at");
            let expires_in_seconds: i64 = payment.get("expires_in_seconds");
            let not_expired: bool = payment.get("not_expired");
            if status == "awaiting_confirmation" && not_expired {
                expires_at
                    .as_deref()
                    .and_then(|expires| viet_qr_details(&old.get::<String, _>("number"), payment.get("amount"), expires, expires_in_seconds))
            } else {
                None
            }
        } else {
            None
        };
        return Ok((
            StatusCode::OK,
            Json(
                json!({"data":{"id":old.get::<u64,_>("id"),"number":old.get::<String,_>("number"),"status":old.get::<String,_>("status"),"total":old.get::<i64,_>("total"),"payment":payment_details}}),
            ),
        ));
    }
    let mut tx = s.db.begin().await.map_err(internal)?;
    let cart_id: Option<u64> =
        sqlx::query("SELECT id FROM carts WHERE user_id=? ORDER BY id DESC LIMIT 1 FOR UPDATE")
            .bind(uid)
            .fetch_optional(&mut *tx)
            .await
            .map_err(internal)?
            .map(|r| r.get("id"));
    let cart_id = cart_id.ok_or_else(|| bad("Giỏ hàng đang trống."))?;
    let saved = sqlx::query(
        "SELECT variant_id,quantity FROM cart_items WHERE cart_id=? ORDER BY variant_id FOR UPDATE",
    )
    .bind(cart_id)
    .fetch_all(&mut *tx)
    .await
    .map_err(internal)?;
    if saved.is_empty() {
        return Err(bad("Giỏ hàng đang trống."));
    }
    let mut requested_items = v
        .items
        .iter()
        .map(|item| (item.variant_id, item.quantity))
        .collect::<Vec<_>>();
    let mut saved_items = saved
        .iter()
        .map(|item| (item.get::<u64, _>("variant_id"), item.get::<i32, _>("quantity")))
        .collect::<Vec<_>>();
    requested_items.sort_unstable();
    saved_items.sort_unstable();
    if requested_items != saved_items {
        return Err(AppErr(
            StatusCode::CONFLICT,
            "cart_changed",
            "Giỏ hàng đã thay đổi. Hãy tải lại giỏ hàng trước khi đặt.".into(),
        ));
    }
    let mut lines = Vec::new();
    let mut subtotal = 0_i64;
    for item in saved {
        let variant: u64 = item.get("variant_id");
        let quantity: i32 = item.get("quantity");
        let row=sqlx::query("SELECT v.id,v.sku,v.color,v.storage,v.price,p.name,p.cost,i.on_hand,i.reserved FROM product_variants v JOIN products p ON p.id=v.product_id JOIN inventories i ON i.variant_id=v.id WHERE v.id=? AND v.is_active=1 AND p.is_active=1 FOR UPDATE").bind(variant).fetch_optional(&mut *tx).await.map_err(internal)?.ok_or_else(||bad("Một sản phẩm không còn được bán."))?;
        if row.get::<i32, _>("on_hand") - row.get::<i32, _>("reserved") < quantity {
            return Err(AppErr(
                StatusCode::CONFLICT,
                "stock_unavailable",
                "Số lượng tồn kho không đủ.".into(),
            ));
        }
        let price: i64 = row.get("price");
        subtotal += price * (quantity as i64);
        lines.push((
            quantity,
            row.get::<String, _>("sku"),
            row.get::<String, _>("color"),
            row.get::<String, _>("storage"),
            price,
            row.get::<String, _>("name"),
            row.get::<i64, _>("cost"),
            variant,
        ));
    }
    let mut promo_id = None;
    let mut discount = 0_i64;
    if let Some(code) = v.promotion_code.as_deref().filter(|x| !x.trim().is_empty()) {
        let promo=sqlx::query("SELECT id,percent_off,min_subtotal FROM promotions WHERE code=? AND is_active=1 AND (starts_at IS NULL OR starts_at<=NOW()) AND (ends_at IS NULL OR ends_at>=NOW()) FOR UPDATE").bind(code.trim().to_uppercase()).fetch_optional(&mut *tx).await.map_err(internal)?.ok_or_else(||bad("Mã giảm giá không hợp lệ hoặc đã hết hạn."))?;
        if subtotal < promo.get::<i64, _>("min_subtotal") {
            return Err(bad("Đơn hàng chưa đạt giá trị tối thiểu."));
        }
        promo_id = Some(promo.get::<u64, _>("id"));
        discount = subtotal * promo.get::<u8, _>("percent_off") as i64 / 100;
    }
    let shipping = if subtotal == 0 { 0 } else { 30000 };
    let total = subtotal - discount + shipping;
    let number = format!(
        "PT{}",
        Uuid::new_v4().simple().to_string()[..12].to_uppercase()
    );
    let oid=sqlx::query("INSERT INTO orders(number,idempotency_key,user_id,recipient,phone,shipping_address,subtotal,discount,shipping_fee,total,status,payment_method,stock_released,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?, 'pending',?,0,NOW(),NOW())").bind(&number).bind(&v.idempotency_key).bind(uid).bind(&v.recipient).bind(&v.phone).bind(&v.shipping_address).bind(subtotal).bind(discount).bind(shipping).bind(total).bind(&v.payment_method).execute(&mut *tx).await.map_err(internal)?.last_insert_id();
    for (qty, sku, color, storage, price, name, cost, variant) in lines {
        order(
            &mut tx, oid, &sku, &name, &color, &storage, variant, qty, price, cost,
        )
        .await?;
    }
    sqlx::query("DELETE FROM cart_items WHERE cart_id=?")
        .bind(cart_id)
        .execute(&mut *tx)
        .await
        .map_err(internal)?;
    sqlx::query("INSERT INTO order_status_histories(order_id,status,note,user_id,created_at,updated_at) VALUES(?,'pending','Đơn hàng đã tiếp nhận',?,NOW(),NOW())").bind(oid).bind(uid).execute(&mut *tx).await.map_err(internal)?;
    let payment_status = if v.payment_method == "cod" {
        "pending"
    } else {
        "awaiting_confirmation"
    };
    let payment_expires_at = if payment_status == "awaiting_confirmation" {
        sqlx::query("INSERT INTO payments(order_id,method,status,amount,expires_at,created_at,updated_at) VALUES(?,?,?, ?,DATE_ADD(NOW(),INTERVAL ? MINUTE),NOW(),NOW())")
            .bind(oid)
            .bind(&v.payment_method)
            .bind(payment_status)
            .bind(total)
            .bind(qr_expiry_minutes())
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        let expiration = sqlx::query("SELECT DATE_FORMAT(expires_at,'%Y-%m-%dT%H:%i:%s') AS expires_at,COALESCE(GREATEST(TIMESTAMPDIFF(SECOND,NOW(),expires_at),0),0) AS expires_in_seconds FROM payments WHERE order_id=? ORDER BY id DESC LIMIT 1")
            .bind(oid)
            .fetch_one(&mut *tx)
            .await
            .map_err(internal)?;
        Some((
            expiration.get::<String, _>("expires_at"),
            expiration.get::<i64, _>("expires_in_seconds"),
        ))
    } else {
        sqlx::query("INSERT INTO payments(order_id,method,status,amount,created_at,updated_at) VALUES(?,?,?, ?,NOW(),NOW())")
            .bind(oid)
            .bind(&v.payment_method)
            .bind(payment_status)
            .bind(total)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        None
    };
    let payment_details = payment_expires_at
        .as_ref()
        .and_then(|(expires, seconds)| viet_qr_details(&number, total, expires, *seconds));
    if let Some(pid) = promo_id {
        sqlx::query("INSERT INTO promotion_usages(promotion_id,order_id,user_id,created_at,updated_at) VALUES(?,?,?,NOW(),NOW())").bind(pid).bind(oid).bind(uid).execute(&mut *tx).await.map_err(internal)?;
    }
    sqlx::query("INSERT INTO activity_logs(user_id,action,subject_type,subject_id,created_at,updated_at) VALUES(?,'order.created','orders',?,NOW(),NOW())").bind(uid).bind(oid).execute(&mut *tx).await.map_err(internal)?;
    let email: Option<String> = sqlx::query("SELECT email FROM users WHERE id=?")
        .bind(uid)
        .fetch_one(&mut *tx)
        .await
        .map_err(internal)?
        .get("email");
    let dedupe_key = format!("order:{number}:placed");
    let mail_payload = json!({
            "event": "placed",
            "number": number.clone(),
            "status": "pending",
            "status_label": "Chờ xác nhận",
            "recipient": v.recipient,
            "payment_method": v.payment_method,
            "total": total,
            "payment": payment_details.clone(),
        });
    enqueue_mail_tx(&mut tx, email.as_deref(), &dedupe_key, mail_payload).await?;
    tx.commit().await.map_err(internal)?;
    Ok((
        StatusCode::CREATED,
        Json(
            json!({"data":{"id":oid,"number":number,"status":"pending","payment_status":payment_status,"subtotal":subtotal,"discount":discount,"shipping_fee":shipping,"total":total,"payment":payment_details}}),
        ),
    ))
}

async fn expire_due_payments(db: &MySqlPool) -> Result<()> {
    let mut tx = db.begin().await.map_err(internal)?;
    let due = sqlx::query("SELECT p.id AS payment_id,o.id AS order_id FROM payments p JOIN orders o ON o.id=p.order_id WHERE p.method IN ('qr','bank_transfer') AND p.status='awaiting_confirmation' AND p.expires_at IS NOT NULL AND p.expires_at<=NOW() AND o.status='pending' ORDER BY p.expires_at LIMIT 50 FOR UPDATE")
        .fetch_all(&mut *tx)
        .await
        .map_err(internal)?;
    for row in due {
        let payment_id: u64 = row.get("payment_id");
        let order_id: u64 = row.get("order_id");
        let result = sqlx::query("UPDATE payments SET status='expired',updated_at=NOW() WHERE id=? AND status='awaiting_confirmation' AND expires_at<=NOW()")
            .bind(payment_id)
            .execute(&mut *tx)
            .await
            .map_err(internal)?;
        if result.rows_affected() == 1 {
            order_transition_tx(
                &mut tx,
                order_id,
                "cancelled",
                None,
                Some("Thanh toán QR hết hạn; đơn hàng tự hủy và tồn kho đã hoàn lại."),
                Some("payment_expired"),
            )
            .await?;
        }
    }
    tx.commit().await.map_err(internal)?;
    Ok(())
}

async fn health() -> Json<Value> {
    Json(json!({"status":"ok"}))
}
#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn slugs_are_lowercase_and_collapse_separators() {
        assert_eq!(slug("  iPhone 17 Pro  "), "iphone-17-pro");
        assert_eq!(slug("Áo + Ốp lưng"), "áo-ốp-lưng");
    }

    #[test]
    fn image_urls_reject_unsafe_schemes_and_allow_local_uploads() {
        assert_eq!(
            safe_image_url(Some(&json!("/images/phone.webp"))).unwrap(),
            Some("/images/phone.webp".into())
        );
        assert!(safe_image_url(Some(&json!("javascript:alert(1)"))).is_err());
        assert_eq!(safe_image_url(None).unwrap(), None);
    }

    #[test]
    fn money_must_be_a_nonnegative_integer() {
        assert_eq!(
            nonnegative_money(&json!({"price": 1200}), "price").unwrap(),
            1200
        );
        assert!(nonnegative_money(&json!({"price": -1}), "price").is_err());
        assert!(nonnegative_money(&json!({"price": 1.5}), "price").is_err());
    }
}

#[tokio::main]
async fn main() -> std::result::Result<(), Box<dyn std::error::Error>> {
    dotenvy::from_filename("../.env").ok();
    dotenvy::dotenv().ok();
    let url = env::var("DATABASE_URL")?;
    let db = MySqlPoolOptions::new()
        .max_connections(20)
        .connect(&url)
        .await?;
    let expiry_db = db.clone();
    tokio::spawn(async move {
        let mut interval = tokio::time::interval(std::time::Duration::from_secs(10));
        loop {
            interval.tick().await;
            if let Err(error) = expire_due_payments(&expiry_db).await {
                eprintln!("QR expiry sweep failed: {error:?}");
            }
        }
    });
    let app = App { db };
    let api = Router::new()
        .route("/health", get(health))
        .route("/api/v1/products", get(products))
        .route("/api/v1/promotions/validate", get(validate_promotion))
        .route("/api/v1/auth/register", post(register))
        .route("/api/v1/auth/login", post(login))
        .route("/api/v1/auth/password-reset/request", post(request_password_reset))
        .route("/api/v1/auth/password-reset/confirm", post(reset_password))
        .route("/api/v1/auth/logout", post(logout))
        .route("/api/v1/cart", get(get_cart).post(add_cart))
        .route("/api/v1/cart/:variant", axum::routing::patch(set_cart))
        .route("/api/v1/orders", post(checkout))
        .route("/api/v1/me/orders", get(me_orders))
        .route("/api/v1/me/wishlist", get(me_wishlist))
        .route(
            "/api/v1/me/wishlist/:product",
            post(save_wishlist).delete(remove_wishlist),
        )
        .route("/api/v1/me/returns", post(request_return))
        .route("/api/v1/me/reviews", post(create_review))
        .route(
            "/api/v1/admin/:resource",
            get(admin_list).post(admin_create),
        )
        .route(
            "/api/v1/admin/:resource/:id",
            axum::routing::patch(admin_update).delete(admin_delete),
        )
        .layer(TraceLayer::new_for_http())
        .with_state(app);
    let addr: SocketAddr = env::var("RUST_API_BIND")
        .unwrap_or_else(|_| "127.0.0.1:8080".into())
        .parse()?;
    let listener = tokio::net::TcpListener::bind(addr).await?;
    axum::serve(listener, api).await?;
    Ok(())
}
