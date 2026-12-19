<div id="backoffice-space" class="hidden min-h-screen flex bg-[#F5F5F7] text-[#1D1D1F]">

        <!-- Floating Sidebar -->
        <aside id="admin-sidebar" class="fixed md:sticky top-4 left-4 z-50 h-[calc(100vh-32px)] w-64 liquid-glass rounded-[24px] flex flex-col transition-smooth -translate-x-[120%] md:translate-x-0 shrink-0 md:ml-3">
            <div class="h-16 px-5 flex items-center justify-between border-b border-[#E5E5EA]/70">
                <div class="sidebar-text overflow-hidden">
                    <div class="font-bold text-sm tracking-[0.06em] text-[#1D1D1F]">MOBILE SHOP</div>
                    <div class="text-[10px] font-medium text-[#86868B] uppercase tracking-wider">Enterprise</div>
                </div>
                <span class="sidebar-compact-mark" aria-hidden="true">PT</span>
                <button onclick="toggleAdminSidebarMobile()" class="md:hidden p-1.5 rounded-full hover:bg-[#E8E9ED]">
                    <i data-lucide="x" class="w-4 h-4"></i>
                </button>
            </div>

            <div class="flex-1 overflow-y-auto py-4 px-3 space-y-5 text-[13px]">
                <div>
                    <div class="sidebar-text px-3 mb-1.5 text-[10px] font-semibold uppercase tracking-[0.1em] text-[#86868B]">Tổng quan</div>
                    <button onclick="switchAdminTab('dashboard')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium bg-[#007AFF]/10 text-[#007AFF]" data-tab="dashboard">
                        <i data-lucide="layout-dashboard" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Dashboard</span>
                    </button>
                    <button onclick="switchSpace('storefront')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth">
                        <i data-lucide="external-link" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Cửa hàng trực tuyến</span>
                    </button>
                </div>

                <div>
                    <div class="sidebar-text px-3 mb-1.5 text-[10px] font-semibold uppercase tracking-[0.1em] text-[#86868B]">Quản lý cửa hàng</div>
                    <button onclick="switchAdminTab('products')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="products">
                        <i data-lucide="smartphone" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Sản phẩm</span>
                    </button>
                    <button onclick="switchAdminTab('brands')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="brands">
                        <i data-lucide="tag" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Danh mục & thương hiệu</span>
                    </button>
                    <button onclick="switchAdminTab('suppliers')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="suppliers">
                        <i data-lucide="building-2" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Nhà cung cấp</span>
                    </button>
                    <button onclick="switchAdminTab('customers')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="customers">
                        <i data-lucide="users" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Khách hàng</span>
                    </button>
                </div>

                <div>
                    <div class="sidebar-text px-3 mb-1.5 text-[10px] font-semibold uppercase tracking-[0.1em] text-[#86868B]">Kho hàng & giao dịch</div>
                    <button onclick="switchAdminTab('imports')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="imports">
                        <i data-lucide="package-plus" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Nhập hàng</span>
                    </button>
                    <button onclick="switchAdminTab('inventory')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="inventory">
                        <i data-lucide="warehouse" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Tồn kho</span>
                    </button>
                    <button onclick="switchAdminTab('orders')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="orders">
                        <i data-lucide="shopping-cart" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Đơn hàng</span>
                    </button>
                    <button onclick="switchAdminTab('payments')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="payments">
                        <i data-lucide="credit-card" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Thanh toán</span>
                    </button>
                </div>

                <div>
                    <div id="extra-admin-menu"></div><div class="sidebar-text px-3 mb-1.5 text-[10px] font-semibold uppercase tracking-[0.1em] text-[#86868B] mt-4">Hệ thống</div>
                    <button onclick="switchAdminTab('users')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="users">
                        <i data-lucide="user-cog" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Người dùng</span>
                    </button>
                    <button onclick="switchAdminTab('rbac')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="rbac">
                        <i data-lucide="shield" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Vai trò & phân quyền</span>
                    </button>
                    <button onclick="switchAdminTab('reports')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="reports">
                        <i data-lucide="bar-chart-3" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Báo cáo thống kê</span>
                    </button>
                    <button onclick="switchAdminTab('logs')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="logs">
                        <i data-lucide="file-text" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Nhật ký hoạt động</span>
                    </button>
                    <button onclick="switchAdminTab('settings')" class="admin-nav w-full flex items-center gap-3 px-3 py-2 rounded-xl font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth" data-tab="settings">
                        <i data-lucide="settings" class="w-4 h-4 stroke-[1.75] shrink-0"></i><span class="sidebar-text">Cài đặt</span>
                    </button>
                </div>
            </div>
            <div class="hidden md:flex p-3 border-t border-[#E5E5EA]/70">
                <button onclick="toggleAdminCollapse()" class="w-full flex items-center justify-center gap-2 py-2 rounded-xl text-xs font-medium text-[#86868B] hover:text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth">
                    <i data-lucide="panel-left-close" class="w-4 h-4 stroke-[1.75]"></i>
                    <span class="sidebar-text">Thu gọn</span>
                </button>
            </div>
        </aside>

        <!-- Main Workspace -->
        <div class="flex-1 flex flex-col min-w-0 p-4 gap-4">
            <!-- Floating Glass Topbar -->
            <header class="sticky top-4 z-30 liquid-glass rounded-2xl h-14 px-4 sm:px-5 flex items-center justify-between gap-4">
                <div class="flex items-center gap-3 min-w-0">
                    <button onclick="toggleAdminSidebarMobile()" class="md:hidden p-2 rounded-lg hover:bg-[#E8E9ED]">
                        <i data-lucide="menu" class="w-4 h-4"></i>
                    </button>
                    <div class="text-xs text-[#86868B] flex items-center gap-1.5 truncate">
                        <span>Quản trị</span>
                        <span>/</span>
                        <span id="admin-breadcrumb" class="font-semibold text-[#1D1D1F]">Dashboard</span>
                    </div>
                </div>

                <div class="flex items-center gap-2 shrink-0">
                    <button onclick="switchSpace('storefront')" class="hidden sm:inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full bg-[#FFFFFF] border border-[#E5E5EA] text-xs font-medium text-[#1D1D1F] hover:bg-[#F5F5F7] transition-smooth">
                        <i data-lucide="store" class="w-3.5 h-3.5"></i> Về Storefront
                    </button>
                    <button onclick="showNotifications()" class="p-2 rounded-full hover:bg-[#E8E9ED]/60 text-[#1D1D1F]" title="Thông báo">
                        <i data-lucide="bell" class="w-4 h-4 stroke-[1.75]"></i>
                    </button>
                    <div class="flex items-center gap-2 pl-2 border-l border-[#E5E5EA]">
                        <div class="w-7 h-7 rounded-full bg-[#1D1D1F] text-white text-[11px] font-semibold flex items-center justify-center">PT</div>
                        <span id="auth-admin-name" class="hidden md:inline text-xs font-medium">Back-office</span><button onclick="logoutAdmin()" class="p-2 rounded-lg hover:bg-[#E8E9ED]/60" aria-label="Đăng xuất quản trị" title="Đăng xuất"><i data-lucide="log-out" class="w-4 h-4"></i></button>
                    </div>
                </div>
            </header>

            <!-- Dynamic Admin Content (Solid White Cards/Tables) -->
            <main id="admin-content" class="flex-1 space-y-5 min-w-0 pb-8"></main>
        </div>
    </div>

    <!-- ==================== MODALS & DRAWERS ==================== -->

    <!-- Product Showcase Modal -->
    <div id="product-modal" class="hidden fixed inset-0 z-50 bg-[#1D1D1F]/30 backdrop-blur-sm flex items-center justify-center p-4">
        <div class="liquid-glass rounded-[28px] p-2 max-w-4xl w-full max-h-[90vh] overflow-y-auto">
            <div class="bg-[#FFFFFF] rounded-[22px] p-6 sm:p-8 relative">
                <button onclick="closeProductModal()" class="absolute top-5 right-5 p-2 rounded-full bg-[#F5F5F7] text-[#1D1D1F] hover:bg-[#E8E9ED] transition-smooth">
                    <i data-lucide="x" class="w-4 h-4"></i>
                </button>
                <div id="product-modal-body" class="grid grid-cols-1 md:grid-cols-2 gap-8"></div>
            </div>
        </div>
    </div>

    <!-- Clean Checkout Drawer (Cart) -->
    <div id="cart-drawer" class="hidden fixed inset-0 z-50">
        <div onclick="toggleCartDrawer(false)" class="absolute inset-0 bg-[#1D1D1F]/25 backdrop-blur-xs"></div>
        <div class="absolute right-0 top-0 bottom-0 w-full max-w-md bg-[#FFFFFF] border-l border-[#E5E5EA] flex flex-col shadow-2xl">
            <div class="h-16 px-6 border-b border-[#E5E5EA] flex items-center justify-between">
                <h3 class="text-base font-semibold text-[#1D1D1F]">Giỏ hàng & Thanh toán</h3>
                <button onclick="toggleCartDrawer(false)" class="p-2 rounded-full hover:bg-[#F5F5F7]">
                    <i data-lucide="x" class="w-4 h-4"></i>
                </button>
            </div>
            <div class="flex-1 overflow-y-auto p-6 space-y-6">
                <div id="cart-items-list" class="space-y-4"></div>

                <!-- Checkout Form -->
                <div class="pt-4 border-t border-[#E5E5EA] space-y-3">
                    <div class="text-xs font-semibold uppercase tracking-wider text-[#86868B]">Thông tin giao hàng</div>
                    <input type="text" id="chk-name" placeholder="Họ và tên người nhận" class="w-full px-3.5 py-2.5 rounded-xl bg-[#F5F5F7] border border-[#E5E5EA] text-sm outline-none focus:border-[#007AFF] focus:bg-[#FFFFFF]">
                    <input type="tel" id="chk-phone" placeholder="Số điện thoại" class="w-full px-3.5 py-2.5 rounded-xl bg-[#F5F5F7] border border-[#E5E5EA] text-sm outline-none focus:border-[#007AFF] focus:bg-[#FFFFFF]">
                    <input type="text" id="chk-address" placeholder="Địa chỉ nhận hàng" class="w-full px-3.5 py-2.5 rounded-xl bg-[#F5F5F7] border border-[#E5E5EA] text-sm outline-none focus:border-[#007AFF] focus:bg-[#FFFFFF]">
                    <div class="grid grid-cols-3 gap-2 pt-1">
                        <label class="flex items-center gap-2 p-2.5 rounded-xl border border-[#E5E5EA] text-xs font-medium cursor-pointer">
                            <input type="radio" name="payMethod" value="COD" checked class="accent-[#007AFF]"> COD
                        </label>
                        <label class="flex items-center gap-2 p-2.5 rounded-xl border border-[#E5E5EA] text-xs font-medium cursor-pointer">
                            <input type="radio" name="payMethod" value="BANK_TRANSFER" class="accent-[#007AFF]"> Chuyển khoản
                        </label>
                        <label class="flex items-center gap-2 p-2.5 rounded-xl border border-[#E5E5EA] text-xs font-medium cursor-pointer">
                            <input type="radio" name="payMethod" value="QR" class="accent-[#007AFF]"> QR
                        </label>
                    </div>
                </div>
            </div>

            <!-- Light Glass Summary -->
            <div class="p-6 border-t border-[#E5E5EA] bg-[#F5F5F7]/90 space-y-3">
                <div class="flex gap-2">
                    <input type="text" id="coupon-code" placeholder="Mã giảm giá (PHUCTHIEN27)" class="flex-1 px-3 py-2 rounded-xl bg-[#FFFFFF] border border-[#E5E5EA] text-xs outline-none">
                    <button onclick="applyCoupon()" class="px-4 py-2 rounded-xl bg-[#1D1D1F] text-white text-xs font-medium">Áp dụng</button>
                </div>
                <div class="space-y-1 text-xs">
                    <div class="flex justify-between text-[#86868B]"><span>Tạm tính</span><span id="cart-subtotal">0₫</span></div>
                    <div class="flex justify-between text-[#248A3D]"><span>Giảm giá</span><span id="cart-discount">-0₫</span></div><div class="flex justify-between text-[#616772]"><span>Phí giao hàng</span><span id="cart-shipping">0₫</span></div>
                    <div class="flex justify-between text-sm font-semibold text-[#1D1D1F] pt-2 border-t border-[#E5E5EA]"><span>Tổng thanh toán</span><span id="cart-total">0₫</span></div>
                </div>
                <button onclick="confirmCheckout()" class="w-full py-3 rounded-full bg-[#1D1D1F] hover:bg-black text-white text-sm font-medium transition-smooth">
                    Xác nhận đặt hàng
                </button>
            </div>
        </div>
    </div>

    <!-- Product editor shared by create and update -->
    <style>.sync-extra.compact{width:min(100%,440px)}.sync-extra.import-editor{width:min(100%,720px)}.sync-import-form,.sync-import-lines{display:grid;gap:12px}.sync-catalogue-section{margin:14px 0}.sync-catalogue-section>h3{font-size:14px;font-weight:650;margin:0 0 8px}.sync-catalogue-table{table-layout:fixed}.sync-catalogue-table th:first-child,.sync-catalogue-table td:first-child{width:38%}.sync-catalogue-table th:nth-child(2),.sync-catalogue-table td:nth-child(2){width:20%}.sync-catalogue-table th:nth-child(3),.sync-catalogue-table td:nth-child(3){width:22%}.sync-catalogue-table th:nth-child(4),.sync-catalogue-table td:nth-child(4){width:20%}@media(min-width:768px) and (max-width:1099px){#admin-sidebar.expanded{width:240px}}@media(min-width:1100px){#admin-sidebar:not(.collapsed){width:240px}}#admin-sidebar:not(.collapsed) .admin-nav,#admin-sidebar:not(.collapsed) .sidebar-text{white-space:nowrap}</style>
    <div id="add-product-modal" class="hidden fixed inset-0 z-[80] bg-[#1D1D1F]/30 backdrop-blur-sm flex items-center justify-center p-4" role="dialog" aria-modal="true" aria-labelledby="np-title">
        <div class="sync-extra wide">
            <div class="sync-extra-head"><h3 id="np-title">Thêm sản phẩm</h3><button type="button" class="btn-icon-glass" data-close-product-editor aria-label="Đóng"><i data-lucide="x" class="w-4 h-4"></i></button></div>
            <form id="np-form" onsubmit="submitNewProduct(event)" class="sync-extra-body sync-fields">
                <label class="sync-field">Mã SKU<input id="np-sku" required maxlength="64" autocomplete="off"></label>
                <label class="sync-field">Tên sản phẩm<input id="np-name" required maxlength="180" placeholder="VD: iPhone 17 Air"></label>
                <label class="sync-field">Thương hiệu<select id="np-brand" required><option value="">Chọn thương hiệu</option></select></label>
                <label class="sync-field">Danh mục<select id="np-category"><option value="">Chọn danh mục</option></select></label>
                <label class="sync-field">Dung lượng<input id="np-storage" required maxlength="16" placeholder="256GB"></label>
                <label class="sync-field">Màu mặc định<input id="np-color" required maxlength="60" value="Đen"></label>
                <label class="sync-field">Các màu (phân cách bằng dấu phẩy)<input id="np-colors" placeholder="Đen, Trắng, Xanh"></label>
                <label class="sync-field">Giá bán (₫)<input type="number" id="np-price" required min="1" step="1"></label>
                <label class="sync-field">Giá vốn (₫)<input type="number" id="np-cost" min="0" step="1" value="0"></label>
                <label class="sync-field">Tồn kho ban đầu<input type="number" id="np-stock" required min="0" step="1" value="0"></label>
                <label class="sync-field">Màn hình<input id="np-screen" maxlength="80" placeholder="6.9 inch OLED 120Hz"></label>
                <label class="sync-field">CPU<input id="np-cpu" maxlength="120"></label>
                <label class="sync-field">RAM<input id="np-ram" maxlength="16"></label>
                <label class="sync-field">Pin<input id="np-battery" maxlength="80"></label>
                <label class="sync-field">URL ảnh<input id="np-image" maxlength="500" placeholder="https://… hoặc /images/…"></label>
                <label class="sync-field">Mô tả<textarea id="np-description" rows="3" class="min-h-20"></textarea></label>
                <div class="col-span-full flex justify-end gap-2 pt-2"><button type="button" data-close-product-editor class="btn-outline">Hủy</button><button type="submit" class="btn-primary">Lưu sản phẩm</button></div>
            </form>
        </div>
    </div>
    <div id="extra-modal" class="hidden fixed inset-0 z-[80] flex items-center justify-center p-4" role="dialog" aria-modal="true" aria-labelledby="extra-title"><div class="absolute inset-0 bg-black/25 backdrop-blur-sm" onclick="closeExtra()"></div><div id="extra-panel" class="sync-extra liquid-glass"><div class="sync-extra-head"><h3 id="extra-title"></h3><button class="btn-icon-glass" onclick="closeExtra()" aria-label="Đóng"><i data-lucide="x" class="w-4 h-4"></i></button></div><div id="extra-body" class="sync-extra-body"></div></div></div>
    <div id="return-request-modal" class="hidden fixed inset-0 z-[95] flex items-center justify-center p-4" role="dialog" aria-modal="true" aria-labelledby="return-request-title">
        <div class="absolute inset-0 bg-black/25 backdrop-blur-sm" onclick="closeReturnRequest()"></div>
        <div class="sync-extra compact relative">
            <div class="sync-extra-head"><h3 id="return-request-title">Yêu cầu đổi trả</h3><button type="button" class="btn-icon-glass" onclick="closeReturnRequest()" aria-label="Đóng"><i data-lucide="x" class="w-4 h-4"></i></button></div>
            <form id="return-request-form" class="sync-extra-body" onsubmit="submitReturnRequest(event)">
                <p class="text-xs text-[#646b76] mb-3">Mô tả lý do đổi trả (ít nhất 10 ký tự).</p>
                <label class="sync-field">Lý do đổi trả<textarea name="reason" rows="4" minlength="10" maxlength="2000" required placeholder="Mô tả tình trạng sản phẩm và lý do bạn muốn đổi trả"></textarea></label>
                <div class="flex justify-end gap-2 pt-4"><button type="button" class="btn-outline" onclick="closeReturnRequest()">Hủy</button><button type="submit" class="btn-primary">Gửi yêu cầu</button></div>
            </form>
        </div>
    </div>
    <!-- Toast Container -->
    <div id="toast-container" class="fixed bottom-20 lg:bottom-6 right-5 z-[100] space-y-2 pointer-events-none"></div>

    <!-- ==================== SCRIPT ==================== -->
