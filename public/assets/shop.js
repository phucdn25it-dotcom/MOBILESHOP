(() => {
  'use strict';
  const $ = id => document.getElementById(id);
  const csrf = () => document.querySelector('meta[name="csrf-token"]')?.content || '';
  const escapeHtml = value => String(value ?? '').replace(/[&<>"']/g, ch => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[ch]));
  const imageHTML = (product, cls='') => product.image ? `<img src="${escapeHtml(product.image)}" alt="${escapeHtml(product.name)}" class="${cls}" onerror="this.hidden=true;this.nextElementSibling.hidden=false"><span hidden class="image-fallback">${escapeHtml(product.brand)}</span>` : `<span class="image-fallback">${escapeHtml(product.brand)}</span>`;
  const money = value => new Intl.NumberFormat('vi-VN', {style:'currency',currency:'VND',maximumFractionDigits:0}).format(Number(value)||0);
  const state = {products:window.initialCatalogue||[], brand:'all', search:'', favorites:new Set(), compare:new Set(), cart:new Map(), coupon:'', couponPercent:0, couponMinSubtotal:0, authMode:'login', resetEmail:'', customer:window.currentCustomer||null, busy:false, checkoutBusy:false, checkoutKey:null};
  let paymentCountdown=null;
  async function api(url, options={}) {
    const response = await fetch(url, {credentials:'same-origin', ...options, headers:{'Accept':'application/json','Content-Type':'application/json','X-CSRF-TOKEN':csrf(), ...(options.headers||{})}});
    const body = await response.json().catch(()=>({}));
    if (!response.ok) throw new Error(body.message || body.error?.message || 'Không thể hoàn tất yêu cầu.');
    return body;
  }
  function toast(message, type='info') {
    const box=$('toast-container'); if(!box){window.alert(message);return}
    const item=document.createElement('div'); item.className='sync-toast'; item.textContent=message; item.dataset.type=type; box.append(item); setTimeout(()=>item.remove(),3200);
  }
  function scrollToSection(id){$(id)?.scrollIntoView({behavior:'smooth',block:'start'})}
  function setBrandFilter(value){state.brand=value;refreshCatalogue();scrollToSection('catalogue')}
  function setBrandFilterFromPill(button){setBrandFilter(button.dataset.brand)}
  function renderCatalogue(){
    const grid=$('catalogue-grid'); if(!grid)return;
    let rows=state.products.filter(p=>(state.brand==='all'||p.brand===state.brand)&&(!state.search||`${p.name} ${p.brand} ${p.sku}`.toLowerCase().includes(state.search.toLowerCase()))&&(!state.favoritesOnly||state.favorites.has(p.id)));
    const price=$('catalogue-price')?.value||'all',ram=$('filter-ram')?.value||'',storage=$('filter-storage')?.value||'',stock=$('filter-stock')?.checked;
    rows=rows.filter(p=>(price==='all'||(price==='under25'?p.price<25000000:p.price>=25000000))&&(!ram||p.ram===ram)&&(!storage||p.storage===storage)&&(!stock||p.stock>0));
    const sort=$('catalogue-sort')?.value; if(sort==='price-asc'||sort==='price-desc')rows.sort((a,b)=>sort==='price-asc'?a.price-b.price:b.price-a.price);
    if($('catalogue-count'))$('catalogue-count').textContent=rows.length;
    const brands=[...new Set(state.products.map(p=>p.brand))]; const pills=$('brand-filter-pills');
    if(pills)pills.innerHTML=['all',...brands].map(b=>`<button class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium ${b===state.brand?'bg-[#1D1D1F] text-white':'text-[#1D1D1F] hover:bg-[#E8E9ED]'}" data-brand="${escapeHtml(b)}" onclick="setBrandFilterFromPill(this)">${escapeHtml(b==='all'?'Tất cả':b)}</button>`).join('');
    grid.innerHTML=rows.length?rows.map(p=>`<article class="sync-product"><div class="sync-image"><button class="sync-image-link" onclick="openProductModal(${p.id})" aria-label="Xem ${escapeHtml(p.name)}">${imageHTML(p,'w-full h-full object-contain')}</button><button class="sync-icon fav ${state.favorites.has(p.id)?'selected':''}" onclick="toggleFavorite(${p.id})" aria-label="Yêu thích"><i data-lucide="heart"></i></button><button class="sync-icon cmp ${state.compare.has(p.id)?'selected':''}" onclick="toggleCompare(${p.id})" aria-label="So sánh"><i data-lucide="columns-2"></i></button></div><div class="sync-info"><small>${escapeHtml(p.brand)}</small><button class="sync-name" onclick="openProductModal(${p.id})">${escapeHtml(p.name)}</button><div class="sync-spec">${escapeHtml(p.storage||'')} · ${escapeHtml(p.ram||'')}</div><strong>${money(p.price)}</strong><span class="sync-stock ${p.stock?'':'out'}">${p.stock?'Còn hàng':'Hết hàng'}</span><button class="btn-secondary" onclick="openProductModal(${p.id})" ${p.stock?'':'disabled'}>Xem sản phẩm <i data-lucide="arrow-right" class="w-3.5 h-3.5"></i></button></div></article>`).join(''):'<div class="sync-empty">Không tìm thấy sản phẩm phù hợp.</div>';
    $('favorites-count')&&($('favorites-count').textContent=state.favorites.size); $('compare-count')&&($('compare-count').textContent=state.compare.size);
    if(window.lucide)window.lucide.createIcons();
  }
  async function refreshCatalogue(){
    const q=new URLSearchParams(); if(state.search)q.set('q',state.search); if(state.brand!=='all')q.set('brand',state.brand);
    const price=$('catalogue-price')?.value; if(price==='over25')q.set('min_price',25000000); if(price==='under25')q.set('max_price',24999999);
    if($('filter-ram')?.value)q.set('ram',$('filter-ram').value); if($('filter-storage')?.value)q.set('storage',$('filter-storage').value); if($('filter-stock')?.checked)q.set('in_stock','true');
    const sort=$('catalogue-sort')?.value; if(sort==='price-asc')q.set('sort','price_asc'); if(sort==='price-desc')q.set('sort','price_desc');
    try{const result=await api(`/api/catalogue?${q}`);state.products=result.data||[];renderCatalogue()}catch(e){if(!state.products.length)toast(e.message,'error')}
  }
  function openSearchOverlay(){ $('search-overlay')?.classList.remove('hidden'); $('overlay-search-input')?.focus() }
  function closeSearchOverlay(){ $('search-overlay')?.classList.add('hidden') }
  function handleOverlaySearch(){state.search=$('overlay-search-input')?.value||'';renderCatalogue();const list=$('overlay-search-results');if(list){list.classList.toggle('hidden',!state.search);list.innerHTML=state.products.filter(p=>`${p.name} ${p.brand}`.toLowerCase().includes(state.search.toLowerCase())).slice(0,6).map(p=>`<button class="w-full text-left px-4 py-3 text-sm hover:bg-[#F5F5F7]" onclick="closeSearchOverlay();openProductModal(${p.id})">${escapeHtml(p.name)} <small class="text-[#86868B]">${escapeHtml(p.brand)}</small></button>`).join('')}}
  function openProductModal(id){const p=state.products.find(x=>x.id===id);if(!p)return;const variants=p.variants||[];$('product-modal-body').innerHTML=`<div class="sync-modal-image"><img src="${escapeHtml(p.image||'')}" alt="${escapeHtml(p.name)}" class="w-full h-full object-contain"></div><div class="space-y-3"><small class="text-[#666]">${escapeHtml(p.brand)} · ${escapeHtml(p.sku)}</small><h3 class="text-2xl font-semibold">${escapeHtml(p.name)}</h3><p class="text-sm">${escapeHtml(p.storage||'')} · ${escapeHtml(p.description||'')}</p><strong class="text-2xl">${money(p.price)}</strong><div class="sync-stock ${p.stock?'':'out'}">${p.stock?'Còn hàng':'Hết hàng'} · ${p.stock} máy</div><label class="sync-field">Màu sắc<select id="detail-variant">${variants.map(v=>`<option value="${v.id}" ${v.stock<1?'disabled':''}>${escapeHtml(v.color)} · ${escapeHtml(v.storage)}${v.stock<1?' (Hết hàng)':''}</option>`).join('')}</select></label><label class="sync-field">Số lượng<input id="detail-qty" type="number" min="1" max="${p.stock}" value="1"></label><div class="sync-spec-grid">${[['Màn hình',p.screen],['CPU',p.cpu],['RAM',p.ram],['Pin',p.battery]].map(([a,b])=>`<div><small>${a}</small><div>${escapeHtml(b||'—')}</div></div>`).join('')}</div><div class="flex flex-wrap gap-2"><button class="btn-primary" ${p.stock?'':'disabled'} onclick="addVariantToCart()">Thêm vào giỏ</button></div></div>`;$('product-modal').classList.remove('hidden');if(window.lucide)window.lucide.createIcons()}
  function closeProductModal(){$('product-modal')?.classList.add('hidden')}
  async function hydrateCart(){if(!state.customer)return;try{const result=await api('/cart');state.cart.clear();(result.data||[]).forEach(row=>{const product=state.products.find(p=>p.id===row.product_id);if(product)state.cart.set(row.variant_id,{variant:{id:row.variant_id,sku:row.sku,color:row.color,storage:row.storage,price:row.price,stock:row.stock},product,quantity:row.quantity})});renderCart()}catch(e){toast(e.message,'error')}}
  async function addVariantToCart(){const v=+$('detail-variant')?.value,qty=+$('detail-qty')?.value||0,p=state.products.find(x=>x.variants?.some(y=>y.id===v)),variant=p?.variants.find(y=>y.id===v);if(!state.customer){closeProductModal();showAuth('login');toast('Đăng nhập để lưu giỏ hàng.');return}if(!variant||qty<1||qty>variant.stock){toast('Vui lòng kiểm tra lựa chọn và số lượng.','warning');return}try{await api('/cart',{method:'POST',body:JSON.stringify({variant_id:v,quantity:qty})});state.checkoutKey=null;closeProductModal();await hydrateCart();toast('Đã cập nhật giỏ hàng.','success')}catch(e){toast(e.message,'error')}}
  async function updateCartQty(id,delta){const item=state.cart.get(Number(id));if(!item)return;const quantity=item.quantity+delta;try{await api(`/cart/${id}`,{method:'PATCH',body:JSON.stringify({variant_id:Number(id),quantity:Math.max(0,quantity)})});state.checkoutKey=null;await hydrateCart()}catch(e){toast(e.message,'error')}}
  function cartTotals(){let subtotal=0;for(const i of state.cart.values())subtotal+=i.variant.price*i.quantity;const discount=subtotal>=state.couponMinSubtotal?Math.floor(subtotal*state.couponPercent/100):0;return{subtotal,discount,shipping:state.cart.size?30000:0}}
  function renderCart(){const list=$('cart-items-list');if(!list)return;list.innerHTML=state.cart.size?[...state.cart.entries()].map(([id,i])=>`<div class="sync-cart-row"><div class="sync-thumb"><img src="${escapeHtml(i.product.image||'')}" alt="" class="w-full h-full object-contain"></div><div class="min-w-0"><div class="font-semibold text-sm">${escapeHtml(i.product.name)}</div><div class="text-xs text-[#666]">${escapeHtml(i.variant.storage)} · ${escapeHtml(i.variant.color)} · ${money(i.variant.price)}</div><div class="flex gap-2 items-center mt-2"><button class="sync-mini" onclick="updateCartQty(${id},-1)">−</button><span>${i.quantity}</span><button class="sync-mini" onclick="updateCartQty(${id},1)">+</button></div></div><button class="sync-link" onclick="updateCartQty(${id},-${i.quantity})">Xóa</button></div>`).join(''):'<div class="sync-empty">Giỏ hàng đang trống.</div>';const t=cartTotals();$('cart-subtotal').textContent=money(t.subtotal);$('cart-discount').textContent='−'+money(t.discount);$('cart-shipping').textContent=money(t.shipping);$('cart-total').textContent=money(t.subtotal-t.discount+t.shipping);$('store-cart-count').textContent=[...state.cart.values()].reduce((n,i)=>n+i.quantity,0)}
  function toggleCartDrawer(open){if(open&&!state.customer){showAuth('login');toast('Đăng nhập để tiếp tục mua hàng.');return}if(open){renderCart();$('chk-name').value=state.customer?.name||'';$('chk-phone').value=state.customer?.phone||''} $('cart-drawer')?.classList.toggle('hidden',!open)}
  async function applyCoupon(){state.checkoutKey=null;const code=$('coupon-code')?.value.trim().toUpperCase()||'';if(!code){state.coupon='';state.couponPercent=0;state.couponMinSubtotal=0;renderCart();toast('Nhập mã giảm giá.','warning');return}try{const q=new URLSearchParams({code,subtotal:String(cartTotals().subtotal)});const result=await api(`/api/promotion?${q}`);state.coupon=result.data.code;state.couponPercent=Number(result.data.percent_off)||0;state.couponMinSubtotal=Number(result.data.min_subtotal)||0;renderCart();toast(`Đã áp dụng mã ${state.coupon} (${state.couponPercent}%).`,'success')}catch(error){state.coupon='';state.couponPercent=0;state.couponMinSubtotal=0;renderCart();toast(error.message,'error')}}
  async function confirmCheckout(){if(state.checkoutBusy)return;if(!state.customer){showAuth('login');return}if(!state.cart.size){toast('Giỏ hàng đang trống.','warning');return}const totals=cartTotals();if(state.coupon&&totals.subtotal<state.couponMinSubtotal){toast(`Đơn hàng cần đạt tối thiểu ${money(state.couponMinSubtotal)} để dùng mã này.`,'warning');return}const recipient=$('chk-name').value.trim(),phone=$('chk-phone').value.trim(),shipping_address=$('chk-address').value.trim();if(!recipient||phone.replace(/\s/g,'').length<9||shipping_address.length<5){toast('Nhập họ tên, số điện thoại và địa chỉ giao hàng hợp lệ.','warning');return}const methods={COD:'cod',BANK_TRANSFER:'bank_transfer',QR:'qr'},method=document.querySelector('[name="payMethod"]:checked')?.value||'COD';state.checkoutKey ||= crypto.randomUUID();state.checkoutBusy=true;const button=document.querySelector('[onclick="confirmCheckout()"]');if(button)button.disabled=true;const body={recipient,phone,shipping_address,payment_method:methods[method]||'cod',items:[...state.cart.values()].map(i=>({variant_id:i.variant.id,quantity:i.quantity})),promotion_code:state.coupon||null,idempotency_key:state.checkoutKey};try{const result=await api('/orders',{method:'POST',body:JSON.stringify(body)});if(result.data?.status==='cancelled'){state.checkoutKey=null;toast(`Đơn ${result.data.number||''} đã bị hủy hoặc QR đã hết hạn. Kiểm tra lịch sử đơn rồi thử đặt lại.`,'warning');return}state.checkoutKey=null;state.cart.clear();state.coupon='';state.couponPercent=0;state.couponMinSubtotal=0;$('cart-drawer').classList.add('hidden');renderCart();if(result.data?.payment&&showPaymentQr(result.data.payment,result.data.number))toast('Quét mã VietQR để thanh toán trước hạn.','success');else toast(`Đã nhận đơn ${result.data?.number||''}.`,'success')}catch(e){toast(e.message,'error')}finally{state.checkoutBusy=false;if(button)button.disabled=false}}
  function toggleFavorite(id){state.favorites.has(id)?state.favorites.delete(id):state.favorites.add(id);renderCatalogue()}
  function showFavorites(){state.favoritesOnly=!state.favoritesOnly;state.brand='all';renderCatalogue();scrollToSection('catalogue')}
  function toggleCompare(id){if(state.compare.has(id))state.compare.delete(id);else if(state.compare.size<4)state.compare.add(id);else toast('Chỉ có thể so sánh tối đa 4 sản phẩm.','warning');renderCatalogue()}
  function showComparison(){const ps=state.products.filter(p=>state.compare.has(p.id));if(!ps.length){toast('Chọn sản phẩm để so sánh.');return}const rows=[['Giá bán','price'],['Thương hiệu','brand'],['Màn hình','screen'],['CPU','cpu'],['RAM','ram'],['Dung lượng','storage'],['Pin','battery'],['Tồn kho','stock']];$('extra-title').textContent='So sánh điện thoại';$('extra-body').innerHTML=`<div class="overflow-x-auto"><table class="sync-table"><thead><tr><th>Thông số</th>${ps.map(p=>`<th>${escapeHtml(p.name)}</th>`).join('')}</tr></thead><tbody>${rows.map(([label,key])=>`<tr><td>${label}</td>${ps.map(p=>`<td>${escapeHtml(key==='price'?money(p[key]):p[key])}</td>`).join('')}</tr>`).join('')}</tbody></table></div>`;$('extra-modal').classList.remove('hidden')}
  function showPaymentQr(payment,number){const qr=payment?.qr||payment;if(!qr?.qr_image_url)return false;if(paymentCountdown)clearInterval(paymentCountdown);$('extra-title').textContent=`Thanh toán đơn ${number}`;$('extra-panel').classList.remove('wide','compact','import-editor');$('extra-body').innerHTML=`<div class="text-center"><img src="${escapeHtml(qr.qr_image_url)}" alt="VietQR" class="mx-auto w-56 h-56 object-contain" referrerpolicy="no-referrer"><strong class="block text-lg mt-2">${money(qr.amount)}</strong><p class="text-xs text-[#666] mt-1">${escapeHtml(qr.bank)} · ${escapeHtml(qr.recipient)}</p></div><dl class="grid grid-cols-[auto_1fr] gap-x-4 gap-y-2 text-xs mt-4"><dt>Ng&#226;n h&#224;ng</dt><dd>${escapeHtml(qr.bank)}</dd><dt>S&#7889; t&#224;i kho&#7843;n</dt><dd>${escapeHtml(qr.account)}</dd><dt>Ch&#7911; t&#224;i kho&#7843;n</dt><dd>${escapeHtml(qr.recipient)}</dd><dt>N&#7897;i dung</dt><dd class="font-semibold">${escapeHtml(qr.reference)}</dd><dt>Th&#7901;i gian c&#242;n l&#7841;i</dt><dd id="payment-countdown" class="font-semibold"></dd></dl>`;$('extra-modal').classList.remove('hidden');const expiresIn=Number(qr.expires_in_seconds),deadline=Number.isFinite(expiresIn)?Date.now()+Math.max(0,expiresIn)*1000:null;const tick=()=>{const end=deadline??new Date(String(qr.expires_at||'').replace(' ','T')).getTime(),left=Math.max(0,Math.ceil((end-Date.now())/1000)),label=$('payment-countdown');if(label)label.textContent=left?`${Math.floor(left/60)}:${String(left%60).padStart(2,'0')}`:'Đã hết hạn';if(!left&&paymentCountdown){clearInterval(paymentCountdown);paymentCountdown=null}};tick();paymentCountdown=setInterval(tick,1000);window.lucide?.createIcons();return true}
  function closeExtra(){if(paymentCountdown){clearInterval(paymentCountdown);paymentCountdown=null}$('extra-modal')?.classList.add('hidden');$('extra-panel')?.classList.remove('import-editor')}
  function showAuth(mode='login'){state.authMode=mode;renderAuth();$('auth-space')?.classList.remove('hidden');$('storefront-space')?.classList.add('hidden');$('backoffice-space')?.classList.add('hidden')}
  function setAuthMode(mode){state.authMode=mode;renderAuth()}
  function authField(label,name,type,placeholder,autocomplete,minimum=1){
    const id=`auth-${name}`;
    const min=type==='password'?`minlength="${minimum}"`:'';
    const extras=name==='otp'?'inputmode="numeric" pattern="[0-9]{6}" maxlength="6"':'';
    const eye=type==='password'?`<button type="button" class="auth-eye" onclick="toggleAuthPassword('${id}',this)" aria-label="Hiện mật khẩu"><i data-lucide="eye" class="w-4 h-4"></i></button>`:'';
    return `<label class="auth-field"><span>${escapeHtml(label)}</span><div class="auth-input-wrap"><input id="${id}" name="${name}" type="${type}" placeholder="${escapeHtml(placeholder)}" autocomplete="${autocomplete}" ${min} ${extras} required>${eye}</div></label>`;
  }
  function toggleAuthPassword(id,button){
    const input=$(id);if(!input)return;
    const show=input.type==='password';input.type=show?'text':'password';
    button.setAttribute('aria-label',show?'Ẩn mật khẩu':'Hiện mật khẩu');
    button.innerHTML=`<i data-lucide="${show?'eye-off':'eye'}" class="w-4 h-4"></i>`;
    if(window.lucide)window.lucide.createIcons();
  }
  function fillDemoAccount(identity='admin@example.test'){
    const identityInput=$('auth-identity'),passwordInput=$('auth-password');
    if(!identityInput||!passwordInput)return;
    identityInput.value=identity;passwordInput.value='PhucThien@2027';$('auth-error').hidden=true;
  }
  function renderAuth(){
    const reg=state.authMode==='register',forgot=state.authMode==='forgot',reset=state.authMode==='reset';
    const tabs=document.querySelector('.auth-tabs');tabs?.classList.toggle('hidden',forgot||reset);
    $('auth-title').textContent=reg?'T\u1ea1o t\u00e0i kho\u1ea3n':forgot?'Qu\u00ean m\u1eadt kh\u1ea9u':reset?'\u0110\u1eb7t l\u1ea1i m\u1eadt kh\u1ea9u':'\u0110\u0103ng nh\u1eadp';
    $('auth-subtitle').textContent=reg?'T\u1ea1o t\u00e0i kho\u1ea3n kh\u00e1ch h\u00e0ng \u0111\u1ec3 \u0111\u1eb7t h\u00e0ng v\u00e0 theo d\u00f5i \u0111\u01a1n.':forgot?'Nh\u1eadp email \u0111\u0103ng k\u00fd \u0111\u1ec3 nh\u1eadn m\u00e3 OTP.':reset?'Nh\u1eadp m\u00e3 OTP trong email v\u00e0 m\u1eadt kh\u1ea9u m\u1edbi.':'S\u1eed d\u1ee5ng email ho\u1eb7c s\u1ed1 \u0111i\u1ec7n tho\u1ea1i \u0111\u1ec3 \u0111\u0103ng nh\u1eadp.';
    $('auth-login-tab').classList.toggle('is-active',!reg);$('auth-register-tab').classList.toggle('is-active',reg);
    let fields=[];
    if(reg)fields=[authField('H\u1ecd v\u00e0 t\u00ean','name','text','Nh\u1eadp h\u1ecd v\u00e0 t\u00ean','name'),authField('Email','email','email','email@example.com','email'),authField('S\u1ed1 \u0111i\u1ec7n tho\u1ea1i','phone','tel','090 000 0000','tel'),authField('M\u1eadt kh\u1ea9u','password','password','Nh\u1eadp m\u1eadt kh\u1ea9u','new-password',10),authField('Nh\u1eadp l\u1ea1i m\u1eadt kh\u1ea9u','password_confirmation','password','Nh\u1eadp l\u1ea1i m\u1eadt kh\u1ea9u','new-password',10)];
    else if(forgot)fields=[authField('Email','email','email','email@example.com','email')];
    else if(reset)fields=[authField('Email','email','email','email@example.com','email'),authField('M\u00e3 OTP','otp','text','6 ch\u1eef s\u1ed1','one-time-code'),authField('M\u1eadt kh\u1ea9u m\u1edbi','password','password','T\u1ed1i thi\u1ec3u 10 k\u00fd t\u1ef1','new-password',10),authField('Nh\u1eadp l\u1ea1i m\u1eadt kh\u1ea9u','password_confirmation','password','Nh\u1eadp l\u1ea1i m\u1eadt kh\u1ea9u','new-password',10)];
    else fields=[authField('Email ho\u1eb7c s\u1ed1 \u0111i\u1ec7n tho\u1ea1i','identity','text','Email ho\u1eb7c s\u1ed1 \u0111i\u1ec7n tho\u1ea1i','username'),authField('M\u1eadt kh\u1ea9u','password','password','Nh\u1eadp m\u1eadt kh\u1ea9u','current-password')];
    $('auth-fields').innerHTML=fields.join('');if(forgot||reset)$('auth-email').value=state.resetEmail;
    $('auth-submit').disabled=false;$('auth-submit').innerHTML=(reg?'T\u1ea1o t\u00e0i kho\u1ea3n':forgot?'G\u1eedi m\u00e3 OTP':reset?'\u0110\u1ed5i m\u1eadt kh\u1ea9u':'\u0110\u0103ng nh\u1eadp')+' <i data-lucide="arrow-right" class="w-4 h-4"></i>';
    $('auth-demo-credentials')?.classList.toggle('hidden',!(!reg&&!forgot&&!reset));
    $('auth-footnote').innerHTML=reg?'\u0110\u00e3 c\u00f3 t\u00e0i kho\u1ea3n? <button type="button" onclick="setAuthMode(\'login\')">\u0110\u0103ng nh\u1eadp</button>':forgot||reset?'<button type="button" onclick="setAuthMode(\'login\')">Quay l\u1ea1i \u0111\u0103ng nh\u1eadp</button>':'Ch\u01b0a c\u00f3 t\u00e0i kho\u1ea3n? <button type="button" onclick="setAuthMode(\'register\')">\u0110\u0103ng k\u00fd</button> · <button type="button" onclick="setAuthMode(\'forgot\')">Qu\u00ean m\u1eadt kh\u1ea9u?</button>';
    $('auth-error').hidden=true;
    const feature=state.products.find(product=>product.sku==='PT-XM-15U')||state.products.find(product=>product.image)||state.products[0],imageHost=$('auth-visual-image');
    if(imageHost){if(feature){imageHost.innerHTML=imageHTML(feature,'w-full h-full object-contain');$('auth-visual-name').textContent=feature.name}else{imageHost.innerHTML='<div class="image-fallback">MOBILE SHOP</div>';$('auth-visual-name').textContent='MOBILE SHOP'}}
    if(window.lucide)window.lucide.createIcons();
  }
  async function submitAuth(event){
    event.preventDefault();if(state.busy)return;state.busy=true;const values=Object.fromEntries(new FormData(event.currentTarget));$('auth-error').hidden=true;
    try{
      if(state.authMode==='forgot'){await api('/password/forgot',{method:'POST',body:JSON.stringify(values)});state.resetEmail=values.email;state.authMode='reset';renderAuth();toast('Neu email ton tai, ma OTP se duoc gui trong it phut.','success');return}
      if(state.authMode==='reset'){await api('/password/reset',{method:'POST',body:JSON.stringify(values)});state.authMode='login';renderAuth();toast('Da doi mat khau. Hay dang nhap bang mat khau moi.','success');return}
      const register=state.authMode==='register',data=await api(register?'/register':'/login',{method:'POST',body:JSON.stringify(values)});
      if(data.csrf_token)document.querySelector('meta[name="csrf-token"]')?.setAttribute('content',data.csrf_token);state.customer=data.user;window.currentCustomer=data.user;closeAuth();updateAuthHeader();await hydrateCart();window.hydrateWishlist?.();if(['administrator','manager','sales','warehouse'].includes(data.user.role))window.switchSpace?.('backoffice');toast(register?'Tao tai khoan thanh cong.':'Dang nhap thanh cong.','success')
    }catch(error){$('auth-error').textContent=error.message;$('auth-error').hidden=false}finally{state.busy=false}
  }
  function closeAuth(){
    $('auth-space')?.classList.add('hidden');
    $('backoffice-space')?.classList.add('hidden');
    $('storefront-space')?.classList.remove('hidden');
  }
  async function logoutCustomer(){
    try{
      const result=await api('/logout',{method:'POST',body:'{}'});
      if(result.csrf_token)document.querySelector('meta[name="csrf-token"]')?.setAttribute('content',result.csrf_token);
    }catch(error){toast(error.message,'error');return}
    state.customer=null;window.currentCustomer=null;state.cart.clear();state.checkoutKey=null;
    closeExtra();closeAuth();renderCart();updateAuthHeader();toast('Đã đăng xuất.','success');
  }
  function updateAuthHeader(){
    const label=$('store-account-label');
    if(label)label.textContent=state.customer?.name||'Tài khoản';
    const button=document.querySelector('[aria-label="Tài khoản khách hàng"]');
    if(button)button.setAttribute('aria-label',state.customer?'Tài khoản của '+(state.customer.name||'bạn'):'Tài khoản khách hàng');
    const count=$('store-cart-count');
    if(count)count.textContent=[...state.cart.values()].reduce((total,item)=>total+item.quantity,0);
  }
  function boot(){
    renderCatalogue();renderCart();updateAuthHeader();
    window.lucide?.createIcons();
    if(state.customer){
      hydrateCart();window.hydrateWishlist?.();
      if(['administrator','manager','sales','warehouse'].includes(state.customer.role))window.switchSpace?.('backoffice');
    }
  }
  Object.assign(window,{scrollToSection,setBrandFilter,setBrandFilterFromPill,renderCatalogue,openSearchOverlay,closeSearchOverlay,handleOverlaySearch,openProductModal,closeProductModal,addVariantToCart,updateCartQty,toggleCartDrawer,applyCoupon,confirmCheckout,toggleFavorite,showFavorites,toggleCompare,showComparison,closeExtra,showPaymentQr,showAuth,setAuthMode,submitAuth,toggleAuthPassword,fillDemoAccount,closeAuth,logoutCustomer,logoutAdmin:logoutCustomer,refreshShopAuthHeader:updateAuthHeader});
  if(document.readyState==='complete')boot();else document.addEventListener('DOMContentLoaded',boot,{once:true});
})();
