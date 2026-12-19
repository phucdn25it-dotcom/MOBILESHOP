-- Safely consolidate duplicate product rows by SKU.
-- Duplicate product rows are soft-deleted; stock and related references are preserved.
SET NAMES utf8mb4;

CREATE TEMPORARY TABLE tmp_product_merge (
    duplicate_sku VARCHAR(64) NOT NULL PRIMARY KEY,
    canonical_sku VARCHAR(64) NOT NULL,
    duplicate_variant_sku VARCHAR(64) NOT NULL,
    canonical_variant_sku VARCHAR(64) NOT NULL
) ENGINE=MEMORY;

INSERT INTO tmp_product_merge (duplicate_sku, canonical_sku, duplicate_variant_sku, canonical_variant_sku) VALUES
('PTTKHT-IP15-128', 'PT-AP-15', 'PTTKHT-IP15-128-DEFAULT', 'PT-AP-15-DEN'),
('PTTKHT-IP16-128', 'PT-AP-16', 'PTTKHT-IP16-128-DEFAULT', 'PT-AP-16-TRANG'),
('PTTKHT-IP16PM-256', 'PT-AP-16PM', 'PTTKHT-IP16PM-256-DEFAULT', 'PT-AP-16PM-TITAN-TU-NHIEN'),
('PTTKHT-SSS25-256', 'PT-SS-S25', 'PTTKHT-SSS25-256-DEFAULT', 'PT-SS-S25-XANH-NAVY'),
('PTTKHT-XM15-256', 'PT-XM-15', 'PTTKHT-XM15-256-DEFAULT', 'PT-XM-15-DEN');

CREATE TEMPORARY TABLE tmp_variant_merge AS
SELECT duplicate_variant.id AS source_variant_id,
       canonical_variant.id AS target_variant_id,
       duplicate_variant.sku AS source_sku,
       canonical_variant.sku AS target_sku
FROM tmp_product_merge mapping
JOIN products duplicate_product ON duplicate_product.sku = mapping.duplicate_sku
JOIN products canonical_product ON canonical_product.sku = mapping.canonical_sku
JOIN product_variants duplicate_variant
  ON duplicate_variant.product_id = duplicate_product.id
 AND duplicate_variant.sku = mapping.duplicate_variant_sku
JOIN product_variants canonical_variant
  ON canonical_variant.product_id = canonical_product.id
 AND canonical_variant.sku = mapping.canonical_variant_sku;

CREATE TEMPORARY TABLE tmp_inventory_merge AS
SELECT mapping.source_variant_id,
       mapping.target_variant_id,
       mapping.source_sku,
       mapping.target_sku,
       COALESCE(source_inventory.on_hand, 0) AS source_on_hand,
       COALESCE(source_inventory.reserved, 0) AS source_reserved
FROM tmp_variant_merge mapping
LEFT JOIN inventories source_inventory ON source_inventory.variant_id = mapping.source_variant_id;

START TRANSACTION;

-- Move customer-facing references to the canonical products.
UPDATE product_images image_row
JOIN products duplicate_product ON duplicate_product.id = image_row.product_id
JOIN tmp_product_merge mapping ON mapping.duplicate_sku = duplicate_product.sku
JOIN products canonical_product ON canonical_product.sku = mapping.canonical_sku
SET image_row.product_id = canonical_product.id
;

UPDATE product_reviews review_row
JOIN products duplicate_product ON duplicate_product.id = review_row.product_id
JOIN tmp_product_merge mapping ON mapping.duplicate_sku = duplicate_product.sku
JOIN products canonical_product ON canonical_product.sku = mapping.canonical_sku
SET review_row.product_id = canonical_product.id
;

INSERT IGNORE INTO wishlists (user_id, product_id, created_at, updated_at)
SELECT wishlist.user_id, canonical_product.id, wishlist.created_at, NOW()
FROM wishlists wishlist
JOIN products duplicate_product ON duplicate_product.id = wishlist.product_id
JOIN tmp_product_merge mapping ON mapping.duplicate_sku = duplicate_product.sku
JOIN products canonical_product ON canonical_product.sku = mapping.canonical_sku;

DELETE wishlist
FROM wishlists wishlist
JOIN products duplicate_product ON duplicate_product.id = wishlist.product_id
JOIN tmp_product_merge mapping ON mapping.duplicate_sku = duplicate_product.sku;

-- Merge stock and reservations while keeping both sides in the inventory ledger.
UPDATE inventories target_inventory
JOIN tmp_inventory_merge mapping ON mapping.target_variant_id = target_inventory.variant_id
JOIN inventories source_inventory ON source_inventory.variant_id = mapping.source_variant_id
SET target_inventory.on_hand = target_inventory.on_hand + source_inventory.on_hand,
    target_inventory.reserved = target_inventory.reserved + source_inventory.reserved,
    target_inventory.updated_at = NOW();

INSERT INTO inventory_transactions
    (variant_id, user_id, quantity_delta, balance_after, reason, reference, created_at, updated_at)
SELECT source_variant_id, NULL, -source_on_hand, 0, 'duplicate_merge',
       CONCAT('merged into ', target_sku), NOW(), NOW()
FROM tmp_inventory_merge
WHERE source_on_hand <> 0 OR source_reserved <> 0;

INSERT INTO inventory_transactions
    (variant_id, user_id, quantity_delta, balance_after, reason, reference, created_at, updated_at)
SELECT mapping.target_variant_id, NULL, mapping.source_on_hand,
       target_inventory.on_hand - target_inventory.reserved,
       'duplicate_merge', CONCAT('merged from ', mapping.source_sku), NOW(), NOW()
FROM tmp_inventory_merge mapping
JOIN inventories target_inventory ON target_inventory.variant_id = mapping.target_variant_id
WHERE mapping.source_on_hand <> 0 OR mapping.source_reserved <> 0;

UPDATE inventories source_inventory
JOIN tmp_inventory_merge mapping ON mapping.source_variant_id = source_inventory.variant_id
SET source_inventory.on_hand = 0,
    source_inventory.reserved = 0,
    source_inventory.updated_at = NOW();

-- Repoint active/history records before hiding the duplicate catalog rows.
INSERT INTO cart_items (cart_id, variant_id, quantity, created_at, updated_at)
SELECT cart_item.cart_id, mapping.target_variant_id, cart_item.quantity, cart_item.created_at, NOW()
FROM cart_items cart_item
JOIN tmp_variant_merge mapping ON mapping.source_variant_id = cart_item.variant_id
ON DUPLICATE KEY UPDATE quantity = cart_items.quantity + VALUES(quantity), updated_at = NOW();

DELETE cart_item
FROM cart_items cart_item
JOIN tmp_variant_merge mapping ON mapping.source_variant_id = cart_item.variant_id;

UPDATE order_items order_item
JOIN tmp_variant_merge mapping ON mapping.source_variant_id = order_item.variant_id
SET order_item.variant_id = mapping.target_variant_id;

UPDATE purchase_order_items purchase_item
JOIN tmp_variant_merge mapping ON mapping.source_variant_id = purchase_item.variant_id
SET purchase_item.variant_id = mapping.target_variant_id;

UPDATE imeis imei
JOIN tmp_variant_merge mapping ON mapping.source_variant_id = imei.variant_id
SET imei.variant_id = mapping.target_variant_id;

UPDATE product_variants duplicate_variant
JOIN products duplicate_product ON duplicate_product.id = duplicate_variant.product_id
JOIN tmp_product_merge mapping ON mapping.duplicate_sku = duplicate_product.sku
SET duplicate_variant.is_active = 0,
    duplicate_variant.updated_at = NOW();

UPDATE products duplicate_product
JOIN tmp_product_merge mapping ON mapping.duplicate_sku = duplicate_product.sku
SET duplicate_product.is_active = 0,
    duplicate_product.deleted_at = COALESCE(duplicate_product.deleted_at, NOW()),
    duplicate_product.updated_at = NOW();

-- These are different storage variants, so keep both and make the capacity explicit.
UPDATE products
SET name = 'Samsung Galaxy S25 Ultra 256GB',
    slug = 'samsung-galaxy-s25-ultra-256gb',
    updated_at = NOW()
WHERE sku = 'PTTKHT-SSS25U-256';

UPDATE products
SET name = 'Samsung Galaxy S25 Ultra 512GB',
    slug = 'samsung-galaxy-s25-ultra-512gb',
    updated_at = NOW()
WHERE sku = 'PT-SS-S25U';

COMMIT;

DROP TEMPORARY TABLE IF EXISTS tmp_inventory_merge;
DROP TEMPORARY TABLE IF EXISTS tmp_variant_merge;
DROP TEMPORARY TABLE IF EXISTS tmp_product_merge;

-- Verify active products no longer repeat by model and storage.
SELECT LOWER(TRIM(name)) AS normalized_name,
       REPLACE(LOWER(TRIM(storage)), ' ', '') AS normalized_storage,
       COUNT(*) AS duplicate_count,
       GROUP_CONCAT(sku ORDER BY sku SEPARATOR ', ') AS skus
FROM products
WHERE is_active = 1 AND deleted_at IS NULL
GROUP BY normalized_name, normalized_storage
HAVING COUNT(*) > 1;
