@extends('layouts.shop')
@section('content')

@php
    $editorialBySku = collect($catalogue)->keyBy('sku');
    $editorialMain = array_merge(['id' => 1, 'sku' => 'PT-AP-17PM', 'name' => 'iPhone 17 Pro Max', 'brand' => 'Apple', 'image' => null, 'price' => 33990000, 'storage' => '256GB'], $editorialBySku->get('PT-AP-17PM', []));
    $editorialSamsung = array_merge(['id' => 2, 'sku' => 'PT-SS-S26U', 'name' => 'Galaxy S26 Ultra', 'brand' => 'Samsung', 'image' => null, 'price' => 30990000, 'storage' => '256GB'], $editorialBySku->get('PT-SS-S26U', []));
    $editorialXiaomi = array_merge(['id' => 3, 'sku' => 'PT-XM-15U', 'name' => 'Xiaomi 15 Ultra', 'brand' => 'Xiaomi', 'image' => null, 'price' => 25490000, 'storage' => '512GB'], $editorialBySku->get('PT-XM-15U', []));
@endphp

    <!-- ==================== STOREFRONT (KHÔNG GIAN KHÁCH HÀNG) ==================== -->
    <div id="storefront-space" class="min-h-screen flex flex-col bg-[#FFFFFF]">

        <div id="admin-preview-bar" class="hidden relative z-30 bg-[#E8F1FF] text-[#1D1D1F] text-xs font-medium px-4 py-2.5">
            <div class="max-w-[1240px] mx-auto flex flex-col sm:flex-row items-start sm:items-center justify-between gap-2 sm:gap-3">
                <p class="flex items-center gap-2"><i data-lucide="shield-check" class="w-4 h-4 text-[#007AFF]"></i><span>Bạn đang xem cửa hàng với quyền quản trị. Các thay đổi sẽ được cập nhật tại đây.</span></p>
                <button type="button" onclick="switchSpace('backoffice')" class="shrink-0 rounded-full bg-[#1D1D1F] px-3 py-1.5 text-[11px] font-semibold text-white hover:bg-[#303033]">Quay lại trang quản trị →</button>
            </div>
        </div>

        <!-- Floating Glass Navigation -->
        <header class="fixed top-4 left-0 right-0 z-40 px-4">
            <div class="max-w-[1240px] mx-auto liquid-glass rounded-full h-14 px-5 flex items-center justify-between gap-4">
                <!-- Wordmark -->
                <a href="#" onclick="scrollToSection('top'); return false;" class="font-bold text-[15px] tracking-[0.06em] text-[#1D1D1F] shrink-0">
                    MOBILE SHOP
                </a>

                <!-- Center Nav (Desktop) -->
                <nav class="hidden md:flex items-center gap-6 text-[13px] font-medium text-[#86868B]">
                    <a href="#top" class="text-[#1D1D1F] hover:text-[#007AFF] transition-smooth">Trang chủ</a>
                    <a href="#catalogue" class="hover:text-[#1D1D1F] transition-smooth">Điện thoại</a>
                    <a href="#brands" class="hover:text-[#1D1D1F] transition-smooth">Thương hiệu</a>
                    <a href="#editorial" class="hover:text-[#1D1D1F] transition-smooth">Bộ sưu tập</a>
                    <a href="#policies" class="hover:text-[#1D1D1F] transition-smooth">Hỗ trợ</a>
                </nav>

                <!-- Right Actions -->
                <div class="flex items-center gap-1.5 shrink-0">
                    <button onclick="openSearchOverlay()" aria-label="Tìm kiếm" class="p-2 rounded-full text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth">
                        <i data-lucide="search" class="w-4 h-4 stroke-[1.75]"></i>
                    </button>
                    <button onclick="openAccount()" aria-label="Tài khoản khách hàng" class="flex items-center gap-1.5 p-2 rounded-full hover:bg-[#E8E9ED]/60"><i data-lucide="user-round" class="w-4 h-4"></i><span id="store-account-label" class="hidden xl:inline text-xs font-medium">Tài khoản</span></button>
                    <button onclick="toggleCartDrawer(true)" aria-label="Giỏ hàng" class="relative p-2 rounded-full text-[#1D1D1F] hover:bg-[#E8E9ED]/60 transition-smooth">
                        <i data-lucide="shopping-bag" class="w-4 h-4 stroke-[1.75]"></i>
                        <span id="store-cart-count" class="absolute top-0.5 right-0.5 min-w-[16px] h-4 px-1 rounded-full bg-[#007AFF] text-white text-[10px] font-semibold flex items-center justify-center">0</span>
                    </button>
                </div>
            </div>
        </header>

        <!-- Search Overlay (Liquid Glass) -->
        <div id="search-overlay" class="hidden fixed inset-0 z-50 bg-[#1D1D1F]/20 backdrop-blur-sm flex items-start justify-center pt-20 px-4">
            <div class="w-full max-w-xl liquid-glass rounded-3xl p-4 space-y-3">
                <div class="flex items-center gap-3 px-3 py-2 bg-[#FFFFFF] rounded-2xl border border-[#E5E5EA]">
                    <i data-lucide="search" class="w-4 h-4 text-[#86868B]"></i>
                    <input type="text" id="overlay-search-input" oninput="handleOverlaySearch()" placeholder="Tìm kiếm iPhone 17 Pro Max, Galaxy S26 Ultra, Xiaomi..." class="flex-1 text-sm bg-transparent outline-none text-[#1D1D1F] placeholder-[#86868B]">
                    <button onclick="closeSearchOverlay()" class="p-1 text-[#86868B] hover:text-[#1D1D1F]">
                        <i data-lucide="x" class="w-4 h-4"></i>
                    </button>
                </div>
                <div id="overlay-search-results" class="bg-[#FFFFFF] rounded-2xl border border-[#E5E5EA] divide-y divide-[#E5E5EA] max-h-72 overflow-y-auto hidden"></div>
            </div>
        </div>

        <!-- Main Storefront Content -->
        <main id="top" class="flex-1">

            <!-- 1. Hero Section (Asymmetric Split Layout) -->
            <section class="bg-gradient-to-b from-[#F5F5F7] to-[#FFFFFF] pt-28 pb-16 sm:pt-36 sm:pb-24 border-b border-[#E5E5EA]">
                <div class="max-w-[1240px] mx-auto px-5 sm:px-8 grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-8 items-center">
                    <div class="lg:col-span-6 space-y-6">
                        <div class="inline-flex items-center gap-2 text-[11px] font-semibold uppercase tracking-[0.12em] text-[#86868B]">
                            <span class="w-1.5 h-1.5 rounded-full bg-[#007AFF]"></span>
                            Bộ sưu tập 2027 • Chính hãng Việt Nam
                        </div>
                        <h1 class="editorial-title text-5xl sm:text-6xl lg:text-[68px] font-semibold text-[#1D1D1F]">
                            Công nghệ.<br>
                            <span class="text-[#86868B]">Theo cách của bạn.</span>
                        </h1>
                        <p class="text-[15px] sm:text-base text-[#86868B] max-w-md leading-relaxed">
                            Không gian trưng bày thiết bị di động cao cấp với ngôn ngữ thiết kế tối giản, chất liệu kim loại tinh xảo và dịch vụ chuẩn mực.
                        </p>
                        <div class="pt-2 flex flex-wrap items-center gap-3">
                            <a href="#catalogue" class="btn-primary">
                                <span>Khám phá ngay</span>
                                <i data-lucide="arrow-right" class="icon-arrow-right"></i>
                            </a>
                            <a href="#editorial" class="btn-secondary">
                                <span>Xem bộ sưu tập</span>
                            </a>
                        </div>
                    </div>
                    <div class="lg:col-span-6 flex items-center justify-center">
                        <div class="relative w-full max-w-[460px] aspect-square flex items-center justify-center">
                            <img src="/images/PT-XM-15U.webp"
                                 alt="Xiaomi 15 Ultra"
                                 fetchpriority="high"
                                 class="w-full h-full object-contain drop-shadow-sm hover:scale-[1.02] transition-smooth duration-500">
                        </div>
                    </div>
                </div>
            </section>

            <!-- 2. Khám phá thương hiệu (Liquid Glass Cards) -->
            <section id="brands" class="bg-[#FFFFFF]">
                <div class="max-w-[1240px] mx-auto px-5 sm:px-8 pt-12 pb-9">
                    <div class="flex items-center justify-between mb-6">
                        <h2 class="text-xs font-semibold uppercase tracking-[0.12em] text-[#86868B]">Khám phá thương hiệu</h2>
                        <button onclick="setBrandFilter('all'); scrollToSection('catalogue')" class="btn-text text-xs text-[#007AFF]">Xem tất cả</button>
                    </div>
                    <div class="flex overflow-x-auto no-scrollbar snap-x snap-mandatory gap-[14px] lg:grid lg:grid-cols-5">
                        <!-- Apple -->
                        <button onclick="setBrandFilter('Apple'); scrollToSection('catalogue')" class="brand-glass-card min-w-[160px] lg:min-w-0 snap-start px-4 flex flex-col items-center justify-center gap-2 text-[#1D1D1F] cursor-pointer">
                            <svg class="w-6 h-6 fill-current" viewBox="0 0 24 24" aria-hidden="true"><path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.96 6.32c.68-.82 1.14-1.96 1.01-3.1-.98.04-2.17.65-2.87 1.47-.62.72-1.17 1.88-1.02 3 .1.01 2.2.05 2.88-1.37z"/></svg>
                            <span class="text-[12px] font-medium tracking-wide text-[#1D1D1F]">Apple</span>
                        </button>
                        <!-- Samsung -->
                        <button onclick="setBrandFilter('Samsung'); scrollToSection('catalogue')" class="brand-glass-card min-w-[160px] lg:min-w-0 snap-start px-4 flex flex-col items-center justify-center gap-2 text-[#1D1D1F] cursor-pointer">
                            <svg class="h-4 w-auto fill-current" viewBox="0 0 120 20" aria-hidden="true"><text x="60" y="15" text-anchor="middle" font-family="Inter, sans-serif" font-weight="800" font-size="15" letter-spacing="2.2">SAMSUNG</text></svg>
                            <span class="text-[12px] font-medium tracking-wide text-[#86868B]">Samsung</span>
                        </button>
                        <!-- Xiaomi -->
                        <button onclick="setBrandFilter('Xiaomi'); scrollToSection('catalogue')" class="brand-glass-card min-w-[160px] lg:min-w-0 snap-start px-4 flex flex-col items-center justify-center gap-2 text-[#1D1D1F] cursor-pointer">
                            <svg class="w-6 h-6 fill-current" viewBox="0 0 24 24" aria-hidden="true"><rect x="2" y="2" width="20" height="20" rx="5.5" fill="#1D1D1F"/><path d="M6.8 16.2V8.2h5.1c1.7 0 2.7 1 2.7 2.7v5.3h-2.1v-5.1c0-.6-.4-1-1-1H8.9v6.1H6.8zm4.2-4.6v4.6H9.6v-4.6h1.4zm5.1-3.4h2.1v8h-2.1v-8z" fill="#FFFFFF"/></svg>
                            <span class="text-[12px] font-medium tracking-wide text-[#1D1D1F]">Xiaomi</span>
                        </button>
                        <!-- OPPO -->
                        <button onclick="setBrandFilter('OPPO'); scrollToSection('catalogue')" class="brand-glass-card min-w-[160px] lg:min-w-0 snap-start px-4 flex flex-col items-center justify-center gap-2 text-[#1D1D1F] cursor-pointer">
                            <svg class="h-4 w-auto fill-current" viewBox="0 0 90 20" aria-hidden="true"><text x="45" y="15" text-anchor="middle" font-family="Inter, sans-serif" font-weight="700" font-size="16" letter-spacing="2.8">oppo</text></svg>
                            <span class="text-[12px] font-medium tracking-wide text-[#86868B]">OPPO</span>
                        </button>
                        <!-- vivo -->
                        <button onclick="setBrandFilter('vivo'); scrollToSection('catalogue')" class="brand-glass-card min-w-[160px] lg:min-w-0 snap-start px-4 flex flex-col items-center justify-center gap-2 text-[#1D1D1F] cursor-pointer">
                            <svg class="h-4 w-auto fill-current" viewBox="0 0 80 20" aria-hidden="true"><text x="40" y="15" text-anchor="middle" font-family="Inter, sans-serif" font-weight="600" font-size="17" letter-spacing="1.5">vivo</text></svg>
                            <span class="text-[12px] font-medium tracking-wide text-[#86868B]">vivo</span>
                        </button>
                    </div>
                </div>
            </section>

            <!-- 3. Điện thoại mới ra mắt (Asymmetric 55:45 Editorial Showcase) -->
            <section id="editorial" class="pt-9 pb-16 sm:pb-24 bg-[#FFFFFF]">
                <div class="max-w-[1240px] mx-auto px-5 sm:px-8 space-y-6">
                    <div class="flex flex-col sm:flex-row sm:items-end justify-between gap-3">
                        <div>
                            <div class="text-[11px] font-semibold uppercase tracking-[0.12em] text-[#86868B]">Editorial Selection</div>
                            <h2 class="editorial-title text-3xl sm:text-4xl font-semibold text-[#1D1D1F] mt-1">Điện thoại mới ra mắt</h2>
                        </div>
                        <p class="text-sm text-[#86868B] max-w-sm">Tuyển chọn những thiết bị flagship có độ hoàn thiện vật liệu và hiệu năng nổi bật nhất năm 2027.</p>
                    </div>

                    <div class="editorial-showcase-grid">
                        <!-- LEFT COLUMN (55%): Flagship Card -->
                        <article class="group rounded-[18px] bg-[#F5F5F7] border border-[#E5E5EA] p-7 sm:p-9 flex flex-col items-center text-center justify-between transition-smooth hover:border-[#86868B]/60">
                            <div class="space-y-1.5">
                                <div class="text-[11px] font-semibold uppercase tracking-[0.12em] text-[#86868B]">Apple • Flagship</div>
                                <h3 class="editorial-title text-3xl sm:text-[38px] font-semibold text-[#1D1D1F]">{{ $editorialMain['name'] }}</h3>
                                <p class="text-sm text-[#86868B]">Khung viền Titan chuẩn hàng không, chip A19 Pro 2nm.</p>
                            </div>

                            <div class="my-6 w-full max-w-[360px] h-[260px] sm:h-[300px] flex items-center justify-center cursor-pointer" onclick="openProductModal({{ (int) $editorialMain['id'] }})">
                                <img src="{{ $editorialMain['image'] ?: '/images/phone-placeholder.svg' }}"
                                     alt="{{ $editorialMain['name'] }}"
                                     onerror="this.onerror=null;this.src='/images/phone-placeholder.svg'"
                                     class="w-full h-full object-contain group-hover:scale-[1.03] transition-smooth duration-500">
                            </div>

                            <div class="flex flex-col items-center gap-3">
                                <div class="text-2xl font-bold text-[#1D1D1F]">{{ number_format((int) $editorialMain['price'], 0, ',', '.') }}₫</div>
                                <button onclick="openProductModal({{ (int) $editorialMain['id'] }})" class="btn-primary">
                                    <span>Khám phá ngay</span>
                                    <i data-lucide="arrow-up-right" class="icon-arrow-up-right"></i>
                                </button>
                            </div>
                        </article>

                        <!-- RIGHT COLUMN (45%): Two Equal-Height Secondary Cards -->
                        <div class="grid grid-rows-2 gap-[14px]">
                            <!-- Secondary Card 1 -->
                            <article class="group rounded-[18px] bg-[#F5F5F7] border border-[#E5E5EA] p-6 flex items-center justify-between gap-4 transition-smooth hover:border-[#86868B]/60">
                                <div class="w-[58%] h-full flex flex-col justify-between">
                                    <div class="space-y-1">
                                        <div class="text-[11px] font-semibold uppercase tracking-[0.1em] text-[#86868B]">Samsung</div>
                                        <h3 class="text-xl sm:text-2xl font-semibold text-[#1D1D1F] leading-tight">{{ $editorialSamsung['name'] }}</h3>
                                        <p class="text-xs text-[#86868B]">{{ $editorialSamsung['storage'] }} • Camera tele 200MP • Titan</p>
                                        <div class="text-lg font-bold text-[#1D1D1F] pt-1.5">{{ number_format((int) $editorialSamsung['price'], 0, ',', '.') }}₫</div>
                                    </div>
                                    <div class="flex items-center justify-between pt-4">
                                        <button onclick="openProductModal({{ (int) $editorialSamsung['id'] }})" class="btn-text">Xem chi tiết</button>
                                        <button onclick="openProductModal({{ (int) $editorialSamsung['id'] }})" class="btn-icon-glass" aria-label="Xem chi tiết {{ $editorialSamsung['name'] }}">
                                            <i data-lucide="arrow-up-right" class="icon-arrow-up-right"></i>
                                        </button>
                                    </div>
                                </div>
                                <div class="w-[42%] h-[180px] sm:h-[200px] flex items-center justify-center cursor-pointer" onclick="openProductModal({{ (int) $editorialSamsung['id'] }})">
                                    <img src="{{ $editorialSamsung['image'] ?: '/images/phone-placeholder.svg' }}"
                                         alt="{{ $editorialSamsung['name'] }}"
                                         onerror="this.onerror=null;this.src='/images/phone-placeholder.svg'"
                                         class="w-full h-full object-contain group-hover:scale-[1.03] transition-smooth duration-500">
                                </div>
                            </article>

                            <!-- Secondary Card 2 -->
                            <article class="group rounded-[18px] bg-[#F5F5F7] border border-[#E5E5EA] p-6 flex items-center justify-between gap-4 transition-smooth hover:border-[#86868B]/60">
                                <div class="w-[58%] h-full flex flex-col justify-between">
                                    <div class="space-y-1">
                                        <div class="text-[11px] font-semibold uppercase tracking-[0.1em] text-[#86868B]">Xiaomi</div>
                                        <h3 class="text-xl sm:text-2xl font-semibold text-[#1D1D1F] leading-tight">{{ $editorialXiaomi['name'] }}</h3>
                                        <p class="text-xs text-[#86868B]">{{ $editorialXiaomi['storage'] }} • Cảm biến 1 inch Leica</p>
                                        <div class="text-lg font-bold text-[#1D1D1F] pt-1.5">{{ number_format((int) $editorialXiaomi['price'], 0, ',', '.') }}₫</div>
                                    </div>
                                    <div class="flex items-center justify-between pt-4">
                                        <button onclick="openProductModal({{ (int) $editorialXiaomi['id'] }})" class="btn-text">Xem chi tiết</button>
                                        <button onclick="openProductModal({{ (int) $editorialXiaomi['id'] }})" class="btn-icon-glass" aria-label="Xem chi tiết {{ $editorialXiaomi['name'] }}">
                                            <i data-lucide="arrow-up-right" class="icon-arrow-up-right"></i>
                                        </button>
                                    </div>
                                </div>
                                <div class="w-[42%] h-[180px] sm:h-[200px] flex items-center justify-center cursor-pointer" onclick="openProductModal({{ (int) $editorialXiaomi['id'] }})">
                                    <img src="{{ $editorialXiaomi['image'] ?: '/images/phone-placeholder.svg' }}"
                                         alt="{{ $editorialXiaomi['name'] }}"
                                         onerror="this.onerror=null;this.src='/images/phone-placeholder.svg'"
                                         class="w-full h-full object-contain group-hover:scale-[1.03] transition-smooth duration-500">
                                </div>
                            </article>
                        </div>
                    </div>
                </div>
            </section>

            <!-- 4. Danh mục đầy đủ (Catalogue) + Floating Filter Bar -->
            <section id="catalogue" class="py-16 sm:py-24 bg-[#F5F5F7] border-t border-[#E5E5EA]">
                <div class="max-w-[1240px] mx-auto px-5 sm:px-8 space-y-8">
                    <div class="flex flex-col md:flex-row md:items-end justify-between gap-4">
                        <div>
                            <div class="text-[11px] font-semibold uppercase tracking-[0.12em] text-[#86868B]">Danh mục thiết bị</div>
                            <h2 class="editorial-title text-3xl sm:text-4xl font-semibold text-[#1D1D1F] mt-1">Tất cả điện thoại</h2>
                        </div>
                        <div class="text-xs text-[#86868B]">Hiển thị <span id="catalogue-count" class="font-semibold text-[#1D1D1F]">0</span> sản phẩm</div>
                    </div>

                    <!-- Floating Liquid Glass Filter Bar -->
                    <div class="sticky top-20 z-30 liquid-glass rounded-2xl p-3 flex flex-wrap items-center justify-between gap-3">
                        <div class="flex items-center gap-1.5 overflow-x-auto no-scrollbar" id="brand-filter-pills">
                            <button onclick="setBrandFilter('all')" class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium bg-[#1D1D1F] text-white transition-smooth" data-brand="all">Tất cả</button>
                            <button onclick="setBrandFilter('Apple')" class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium text-[#1D1D1F] hover:bg-[#E8E9ED] transition-smooth" data-brand="Apple">Apple</button>
                            <button onclick="setBrandFilter('Samsung')" class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium text-[#1D1D1F] hover:bg-[#E8E9ED] transition-smooth" data-brand="Samsung">Samsung</button>
                            <button onclick="setBrandFilter('Xiaomi')" class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium text-[#1D1D1F] hover:bg-[#E8E9ED] transition-smooth" data-brand="Xiaomi">Xiaomi</button>
                            <button onclick="setBrandFilter('OPPO')" class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium text-[#1D1D1F] hover:bg-[#E8E9ED] transition-smooth" data-brand="OPPO">OPPO</button>
                            <button onclick="setBrandFilter('vivo')" class="brand-pill px-3.5 py-1.5 rounded-full text-xs font-medium text-[#1D1D1F] hover:bg-[#E8E9ED] transition-smooth" data-brand="vivo">vivo</button>
                        </div>

                        <div class="flex flex-wrap items-center gap-2 ml-auto">
                            <button id="fav-toggle" onclick="showFavorites()" class="sync-quick"><i data-lucide="heart" class="w-4 h-4"></i> Yêu thích <span id="favorites-count">0</span></button>
                            <button onclick="showComparison()" class="sync-quick"><i data-lucide="columns-2" class="w-4 h-4"></i> So sánh <span id="compare-count">0</span></button>
                            <select id="filter-ram" onchange="renderCatalogue()" class="sync-select" aria-label="RAM"><option value="">RAM</option><option>8GB</option><option>12GB</option><option>16GB</option></select>
                            <select id="filter-storage" onchange="renderCatalogue()" class="sync-select" aria-label="Dung lượng"><option value="">Dung lượng</option><option>128GB</option><option>256GB</option><option>512GB</option><option>1TB</option></select>
                            <label class="sync-quick"><input type="checkbox" id="filter-stock" onchange="renderCatalogue()"> Còn hàng</label>
                            <select id="catalogue-price" onchange="renderCatalogue()" class="px-3 py-1.5 rounded-full bg-[#FFFFFF] border border-[#E5E5EA] text-xs font-medium text-[#1D1D1F] outline-none">
                                <option value="all">Mọi mức giá</option>
                                <option value="under25">Dưới 25 triệu</option>
                                <option value="over25">Trên 25 triệu</option>
                            </select>
                            <select id="catalogue-sort" onchange="renderCatalogue()" class="px-3 py-1.5 rounded-full bg-[#FFFFFF] border border-[#E5E5EA] text-xs font-medium text-[#1D1D1F] outline-none">
                                <option value="newest">Mới nhất</option>
                                <option value="price-asc">Giá tăng dần</option>
                                <option value="price-desc">Giá giảm dần</option>
                            </select>
                        </div>
                    </div>

                    <!-- Product Grid (Solid White/Light Cards, Minimal Border) -->
                    <div id="catalogue-grid" class="sync-grid">
                        <!-- Rendered via JS -->
                    </div>
                </div>
            </section>

            <!-- 5. Chính sách bảo hành & hỗ trợ (Swiss Grid 4 Columns) -->
            <section id="policies" class="bg-[#FFFFFF] border-t border-[#E5E5EA]">
                <div class="max-w-[1240px] mx-auto px-5 sm:px-8 py-16">
                    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 border-t border-l border-[#E5E5EA]">
                        <div class="p-7 border-r border-b border-[#E5E5EA] space-y-3">
                            <i data-lucide="shield-check" class="w-5 h-5 text-[#1D1D1F] stroke-[1.5]"></i>
                            <h3 class="text-sm font-semibold text-[#1D1D1F]">Bảo hành 12–24 tháng</h3>
                            <p class="text-xs text-[#86868B] leading-relaxed">Toàn bộ thiết bị được bảo hành chính hãng tại hệ thống ủy quyền toàn quốc.</p>
                        </div>
                        <div class="p-7 border-r border-b border-[#E5E5EA] space-y-3">
                            <i data-lucide="refresh-cw" class="w-5 h-5 text-[#1D1D1F] stroke-[1.5]"></i>
                            <h3 class="text-sm font-semibold text-[#1D1D1F]">Đổi mới trong 30 ngày</h3>
                            <p class="text-xs text-[#86868B] leading-relaxed">Hỗ trợ đổi máy mới tương đương nếu phát sinh lỗi phần cứng từ nhà sản xuất.</p>
                        </div>
                        <div class="p-7 border-r border-b border-[#E5E5EA] space-y-3">
                            <i data-lucide="truck" class="w-5 h-5 text-[#1D1D1F] stroke-[1.5]"></i>
                            <h3 class="text-sm font-semibold text-[#1D1D1F]">Giao nhanh 2 giờ</h3>
                            <p class="text-xs text-[#86868B] leading-relaxed">Miễn phí vận chuyển hỏa tốc nội thành Đà Nẵng và bảo hiểm hàng hóa toàn quốc.</p>
                        </div>
                        <div class="p-7 border-r border-b border-[#E5E5EA] space-y-3">
                            <i data-lucide="credit-card" class="w-5 h-5 text-[#1D1D1F] stroke-[1.5]"></i>
                            <h3 class="text-sm font-semibold text-[#1D1D1F]">Trả góp 0% lãi suất</h3>
                            <p class="text-xs text-[#86868B] leading-relaxed">Thủ tục tinh gọn qua thẻ tín dụng, duyệt nhanh không cần chứng minh thu nhập.</p>
                        </div>
                    </div>
                </div>
            </section>
        </main>

        <!-- Mobile Floating Liquid Glass Bottom Navigation -->
        <nav class="md:hidden fixed bottom-4 left-4 right-4 z-40 liquid-glass rounded-full px-2 py-2 flex items-center justify-around">
            <a href="#top" class="flex flex-col items-center gap-0.5 px-3 py-1 text-[#1D1D1F]">
                <i data-lucide="home" class="w-4 h-4 stroke-[1.75]"></i>
                <span class="text-[10px] font-medium">Trang chủ</span>
            </a>
            <a href="#catalogue" class="flex flex-col items-center gap-0.5 px-3 py-1 text-[#86868B]">
                <i data-lucide="smartphone" class="w-4 h-4 stroke-[1.75]"></i>
                <span class="text-[10px] font-medium">Điện thoại</span>
            </a>
            <button onclick="openSearchOverlay()" class="flex flex-col items-center gap-0.5 px-3 py-1 text-[#86868B]">
                <i data-lucide="search" class="w-4 h-4 stroke-[1.75]"></i>
                <span class="text-[10px] font-medium">Tìm kiếm</span>
            </button>
            <button onclick="toggleCartDrawer(true)" class="flex flex-col items-center gap-0.5 px-3 py-1 text-[#86868B]">
                <i data-lucide="shopping-bag" class="w-4 h-4 stroke-[1.75]"></i>
                <span class="text-[10px] font-medium">Giỏ hàng</span>
            </button>
            <button onclick="openAccount()" class="flex flex-col items-center gap-0.5 px-3 py-1 text-[#1D1D1F]">
                <i data-lucide="user-round" class="w-4 h-4 stroke-[1.75]"></i>
                <span class="text-[10px] font-medium">Tài khoản</span>
            </button>
        </nav>
    </div>



@include('auth.panel')
@include('admin.panel')
@endsection
