<section id="auth-space" class="hidden" aria-label="Đăng nhập và đăng ký">
  <header class="auth-header">
    <button onclick="closeAuth()" class="auth-wordmark" aria-label="Về trang chủ">MOBILE SHOP<span>.</span></button>
    <button onclick="closeAuth()" class="auth-back"><i data-lucide="arrow-left" class="w-4 h-4"></i><span>Về cửa hàng</span></button>
  </header>
  <div class="auth-layout">
    <aside class="auth-visual" aria-label="Sản phẩm nổi bật">
      <div class="auth-visual-copy"><h2>Công nghệ.<br><span>Theo cách của bạn.</span></h2></div>
      <div id="auth-visual-image" class="auth-product-image"></div>
      <div class="auth-visual-caption"><strong id="auth-visual-name"></strong><i data-lucide="smartphone" class="w-4 h-4"></i></div>
    </aside>
    <main class="auth-main">
      <div class="auth-card">
        <div class="auth-tabs" aria-label="Chọn đăng nhập hoặc đăng ký">
          <button id="auth-login-tab" class="is-active" onclick="setAuthMode('login')">Đăng nhập</button>
          <button id="auth-register-tab" onclick="setAuthMode('register')">Đăng ký</button>
        </div>
        <h1 id="auth-title">Đăng nhập</h1><p id="auth-subtitle"></p>
        <form onsubmit="submitAuth(event)" class="auth-form">
          <div id="auth-fields"></div>
          <div id="auth-error" class="auth-error" role="alert" hidden></div>
          <button class="auth-submit" id="auth-submit" type="submit">Đăng nhập <i data-lucide="arrow-right" class="w-4 h-4"></i></button>
        </form>
        <details id="auth-demo-credentials" class="auth-demo hidden">
          <summary>Tài khoản dùng thử</summary>
          <div class="auth-demo-content">
            <p>Quản trị: admin@example.test</p>
            <p>Quản lý: manager@example.test</p>
            <p>Bán hàng: sales@example.test</p>
            <p>Kho: warehouse@example.test</p>
            <p>Mật khẩu chung: <strong>PhucThien@2027</strong></p>
            <button type="button" onclick="fillDemoAccount('admin@example.test')">Điền tài khoản quản trị mẫu</button>
          </div>
        </details>
        <p id="auth-footnote" class="auth-footnote"></p>
        <p class="auth-note"><i data-lucide="info" class="w-3.5 h-3.5"></i> Thông tin đăng nhập được kiểm tra với cửa hàng hiện tại.</p>
      </div>
    </main>
  </div>
  <footer class="auth-footer"><span>© MOBILE SHOP</span><button onclick="closeAuth();trackOrderForm()">Tra cứu đơn hàng</button></footer>
</section>

    <!-- ==================== BACK-OFFICE (ENTERPRISE DASHBOARD) ==================== -->
