-- Import product JSON into the MobileShop MariaDB schema.
-- Safe to run again: existing products, variants, and inventory are not overwritten.
SET NAMES utf8mb4;

DROP TEMPORARY TABLE IF EXISTS tmp_import_products;
DROP TEMPORARY TABLE IF EXISTS tmp_import_variants;
DROP TEMPORARY TABLE IF EXISTS tmp_import_new_inventory;

CREATE TEMPORARY TABLE tmp_import_products (
    sku VARCHAR(100) NOT NULL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    product_slug VARCHAR(255) NOT NULL,
    brand_name VARCHAR(100) NOT NULL,
    category_name VARCHAR(100) NOT NULL,
    description TEXT NULL,
    image_url VARCHAR(2048) NULL,
    price BIGINT NOT NULL,
    cost BIGINT NOT NULL,
    ram VARCHAR(16) NULL,
    storage VARCHAR(16) NULL,
    screen VARCHAR(80) NULL,
    cpu VARCHAR(120) NULL,
    battery VARCHAR(80) NULL,
    opening_stock INT NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO tmp_import_products (sku, name, product_slug, brand_name, category_name, description, image_url, price, cost, ram, storage, screen, cpu, battery, opening_stock) VALUES
('PT-XM-15U', 'Xiaomi 15 Ultra', 'xiaomi-15-ultra-pt-xm-15u', 'Xiaomi', 'Điện thoại', 'Flagship nhiếp ảnh với hệ thống ống kính Leica chuyên nghiệp và hiệu năng mạnh mẽ.', 'https://images.pexels.com/photos/32162277/pexels-photo-32162277/free-photo-of-close-up-of-smartphone-camera-lenses.jpeg', 25490000, 22500000, '16GB', '512GB', '6.73 inch LTPO AMOLED 120Hz', 'Snapdragon 8 Elite', '5400mAh', 4),
('PT-AP-16PM', 'iPhone 16 Pro Max', 'iphone-16-pro-max-pt-ap-16pm', 'Apple', 'Điện thoại', 'Thiết kế khung Titan siêu bền, nút điều khiển Camera Control mới cùng thời lượng pin ấn tượng.', 'https://images.pexels.com/photos/27668946/pexels-photo-27668946.jpeg?cs=srgb&dl=pexels-adriel-arevalo-418925663-27668946.jpg&fm=jpg', 34990000, 31000000, '8GB', '256GB', '6.9 inch Super Retina XDR 120Hz', 'Apple A18 Pro', '4685mAh', 12),
('PT-AP-16P', 'iPhone 16 Pro', 'iphone-16-pro-pt-ap-16p', 'Apple', 'Điện thoại', 'Kích thước gọn gàng, quay video 4K 120fps Dolby Vision đẳng cấp.', 'https://images.pexels.com/photos/17518760/pexels-photo-17518760/free-photo-of-close-up-of-an-iphone.jpeg', 28990000, 25800000, '8GB', '128GB', '6.3 inch Super Retina XDR 120Hz', 'Apple A18 Pro', '3582mAh', 15),
('PT-AP-16', 'iPhone 16', 'iphone-16-pt-ap-16', 'Apple', 'Điện thoại', 'Hiệu năng vượt trội với chip A18 hỗ trợ Apple Intelligence và camera dọc hiện đại.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 22990000, 20000000, '8GB', '128GB', '6.1 inch OLED 60Hz', 'Apple A18', '3561mAh', 20),
('PT-AP-16PL', 'iPhone 16 Plus', 'iphone-16-plus-pt-ap-16pl', 'Apple', 'Điện thoại', 'Màn hình lớn sắc nét cùng viên pin bền bỉ suốt ngày dài.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 28990000, 25500000, '8GB', '256GB', '6.7 inch OLED 60Hz', 'Apple A18', '4674mAh', 8),
('PT-SS-S25U', 'Samsung Galaxy S25 Ultra', 'samsung-galaxy-s25-ultra-pt-ss-s25u', 'Samsung', 'Điện thoại', 'Tích hợp bút S-Pen, camera 200MP và bộ tính năng Galaxy AI thông minh.', 'https://images.pexels.com/photos/16812192/pexels-photo-16812192.jpeg?cs=srgb&dl=pexels-xtrovarts-16812192.jpg&fm=jpg', 33990000, 29500000, '12GB', '512GB', '6.9 inch Dynamic AMOLED 2X 120Hz', 'Snapdragon 8 Elite for Galaxy', '5000mAh', 10),
('PT-SS-S25P', 'Samsung Galaxy S25+', 'samsung-galaxy-s25-pt-ss-s25p', 'Samsung', 'Điện thoại', 'Màn hình QHD+ rực rỡ, thiết kế viền mỏng tinh tế.', 'https://images.pexels.com/photos/34147387/pexels-photo-34147387/free-photo-of-minimalist-smartphone-mockup-with-indoor-greenery.jpeg', 26990000, 23500000, '12GB', '256GB', '6.7 inch Dynamic AMOLED 2X 120Hz', 'Snapdragon 8 Elite for Galaxy', '4900mAh', 9),
('PT-SS-S25', 'Samsung Galaxy S25', 'samsung-galaxy-s25-pt-ss-s25', 'Samsung', 'Điện thoại', 'Smartphone nhỏ gọn mạnh mẽ, cầm nắm thoải mái bằng một tay.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 22990000, 19800000, '12GB', '256GB', '6.2 inch Dynamic AMOLED 2X 120Hz', 'Snapdragon 8 Elite for Galaxy', '4000mAh', 14),
('PT-SS-ZF6', 'Samsung Galaxy Z Fold6', 'samsung-galaxy-z-fold6-pt-ss-zf6', 'Samsung', 'Điện thoại', 'Điện thoại gập đa nhiệm đỉnh cao, mỏng nhẹ hơn và hỗ trợ AI toàn diện.', 'https://images.pexels.com/photos/19673607/pexels-photo-19673607/free-photo-of-close-up-of-foldable-smartphone.jpeg', 43990000, 38500000, '12GB', '512GB', '7.6 inch Foldable AMOLED 120Hz', 'Snapdragon 8 Gen 3', '4400mAh', 5),
('PT-SS-ZFL6', 'Samsung Galaxy Z Flip6', 'samsung-galaxy-z-flip6-pt-ss-zfl6', 'Samsung', 'Điện thoại', 'Thiết kế gập vỏ sò thời trang, màn hình phụ thông minh FlexWindow.', 'https://images.pexels.com/photos/19673607/pexels-photo-19673607/free-photo-of-close-up-of-foldable-smartphone.jpeg', 26990000, 23000000, '12GB', '256GB', '6.7 inch Foldable AMOLED 120Hz', 'Snapdragon 8 Gen 3', '4000mAh', 11),
('PT-XM-15P', 'Xiaomi 15 Pro', 'xiaomi-15-pro-pt-xm-15p', 'Xiaomi', 'Điện thoại', 'Viên pin Silicon-Carbon dung lượng khủng 6100mAh cùng sạc nhanh 90W.', 'https://images.pexels.com/photos/32162277/pexels-photo-32162277/free-photo-of-close-up-of-smartphone-camera-lenses.jpeg', 21990000, 18900000, '16GB', '512GB', '6.73 inch LTPO OLED 120Hz', 'Snapdragon 8 Elite', '6100mAh', 7),
('PT-XM-15', 'Xiaomi 15', 'xiaomi-15-pt-xm-15', 'Xiaomi', 'Điện thoại', 'Viền màn hình siêu mỏng đều 4 cạnh, hiệu năng flagship trong thân máy nhỏ gọn.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 17990000, 15200000, '12GB', '256GB', '6.36 inch OLED 120Hz', 'Snapdragon 8 Elite', '5400mAh', 18),
('PT-XM-14T', 'Xiaomi 14T Pro', 'xiaomi-14t-pro-pt-xm-14t', 'Xiaomi', 'Điện thoại', 'Chụp đêm xuất sắc với Leica Summilux và sạc siêu tốc HyperCharge 120W.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 16990000, 14500000, '12GB', '512GB', '6.67 inch AMOLED 144Hz', 'MediaTek Dimensity 9300+', '5000mAh', 13),
('PT-OP-FX8U', 'OPPO Find X8 Ultra', 'oppo-find-x8-ultra-pt-op-fx8u', 'OPPO', 'Điện thoại', 'Hệ thống camera kép tiềm vọng hợp tác cùng Hasselblad.', 'https://images.pexels.com/photos/32162277/pexels-photo-32162277/free-photo-of-close-up-of-smartphone-camera-lenses.jpeg', 26990000, 23200000, '16GB', '512GB', '6.82 inch LTPO OLED 120Hz', 'Snapdragon 8 Elite', '6100mAh', 6),
('PT-OP-FX8', 'OPPO Find X8', 'oppo-find-x8-pt-op-fx8', 'OPPO', 'Điện thoại', 'Thiết kế mỏng nhẹ sang trọng, chụp ảnh chân dung AI sắc nét.', 'https://images.pexels.com/photos/19217226/pexels-photo-19217226/free-photo-of-furniture-on-a-phone-screen.jpeg?cs=tinysrgb&dpr=1&w=500', 22990000, 19500000, '16GB', '256GB', '6.59 inch AMOLED 120Hz', 'MediaTek Dimensity 9400', '5630mAh', 10),
('PT-OP-FN3', 'OPPO Find N3 Flip', 'oppo-find-n3-flip-pt-op-fn3', 'OPPO', 'Điện thoại', 'Điện thoại gập với bộ 3 camera Hasselblad chuyên nghiệp.', 'https://images.pexels.com/photos/19673607/pexels-photo-19673607/free-photo-of-close-up-of-foldable-smartphone.jpeg', 19990000, 17000000, '12GB', '256GB', '6.8 inch AMOLED 120Hz', 'MediaTek Dimensity 9200', '4300mAh', 7),
('PT-OP-R13P', 'OPPO Reno13 Pro', 'oppo-reno13-pro-pt-op-r13p', 'OPPO', 'Điện thoại', 'Chuyên gia chân dung AI, kháng nước bụi IP69 bền bỉ.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 18990000, 16200000, '12GB', '512GB', '6.83 inch OLED 120Hz', 'MediaTek Dimensity 8350', '5800mAh', 12),
('PT-OP-R13', 'OPPO Reno13', 'oppo-reno13-pt-op-r13', 'OPPO', 'Điện thoại', 'Mặt lưng kính nguyên khối thời thượng, thiết kế mỏng nhẹ.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 14990000, 12500000, '12GB', '256GB', '6.59 inch OLED 120Hz', 'MediaTek Dimensity 8350', '5600mAh', 16),
('PT-VV-X200P', 'Vivo X200 Pro', 'vivo-x200-pro-pt-vv-x200p', 'Vivo', 'Điện thoại', 'Ống kính Zeiss APO 200MP cho khả năng zoom xa chi tiết vượt trội.', 'https://images.pexels.com/photos/32162277/pexels-photo-32162277/free-photo-of-close-up-of-smartphone-camera-lenses.jpeg', 24990000, 21500000, '16GB', '512GB', '6.78 inch LTPO AMOLED 120Hz', 'MediaTek Dimensity 9400', '6000mAh', 5),
('PT-VV-X200', 'Vivo X200', 'vivo-x200-pt-vv-x200', 'Vivo', 'Điện thoại', 'Hiệu năng mạnh mẽ, tối ưu năng lượng ấn tượng.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 18990000, 16000000, '12GB', '256GB', '6.67 inch OLED 120Hz', 'MediaTek Dimensity 9400', '5800mAh', 8),
('PT-VV-V40', 'Vivo V40', 'vivo-v40-pt-vv-v40', 'Vivo', 'Điện thoại', 'Vòng sáng Aura thông minh hỗ trợ chụp ảnh chân dung thiếu sáng.', 'https://images.pexels.com/photos/34147387/pexels-photo-34147387/free-photo-of-minimalist-smartphone-mockup-with-indoor-greenery.jpeg', 12990000, 10800000, '12GB', '256GB', '6.78 inch AMOLED 120Hz', 'Snapdragon 7 Gen 3', '5500mAh', 14),
('PT-AP-15PM', 'iPhone 15 Pro Max', 'iphone-15-pro-max-pt-ap-15pm', 'Apple', 'Điện thoại', 'Cổng USB-C tốc độ cao, camera tele 5x và thiết kế Titan bền nhẹ.', 'https://images.pexels.com/photos/27668946/pexels-photo-27668946.jpeg?cs=srgb&dl=pexels-adriel-arevalo-418925663-27668946.jpg&fm=jpg', 29490000, 26500000, '8GB', '256GB', '6.7 inch Super Retina XDR 120Hz', 'Apple A17 Pro', '4441mAh', 9),
('PT-AP-15', 'iPhone 15', 'iphone-15-pt-ap-15', 'Apple', 'Điện thoại', 'Dynamic Island tiện lợi, camera chính 48MP sắc nét.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 19490000, 17200000, '6GB', '128GB', '6.1 inch OLED 60Hz', 'Apple A16 Bionic', '3349mAh', 22),
('PT-AP-14', 'iPhone 14', 'iphone-14-pt-ap-14', 'Apple', 'Điện thoại', 'Hiệu năng ổn định, hệ sinh thái iOS mượt mà và lâu dài.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 15990000, 13800000, '6GB', '128GB', '6.1 inch OLED 60Hz', 'Apple A15 Bionic', '3279mAh', 17),
('PT-AP-13', 'iPhone 13', 'iphone-13-pt-ap-13', 'Apple', 'Điện thoại', 'Lựa chọn quốc dân với mức giá dễ tiếp cận và camera chất lượng.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 13490000, 11500000, '4GB', '128GB', '6.1 inch OLED 60Hz', 'Apple A15 Bionic', '3240mAh', 25),
('PT-SS-S24U', 'Samsung Galaxy S24 Ultra', 'samsung-galaxy-s24-ultra-pt-ss-s24u', 'Samsung', 'Điện thoại', 'Khung viền Titan cao cấp, màn hình phẳng chống chói Gorilla Armor.', 'https://images.pexels.com/photos/16812192/pexels-photo-16812192.jpeg?cs=srgb&dl=pexels-xtrovarts-16812192.jpg&fm=jpg', 27490000, 24000000, '12GB', '256GB', '6.8 inch Dynamic AMOLED 2X 120Hz', 'Snapdragon 8 Gen 3', '5000mAh', 10),
('PT-SS-A55', 'Samsung Galaxy A55 5G', 'samsung-galaxy-a55-5g-pt-ss-a55', 'Samsung', 'Điện thoại', 'Khung kim loại chắc chắn, kháng nước IP67 ở phân khúc tầm trung.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 9490000, 8000000, '8GB', '128GB', '6.6 inch Super AMOLED 120Hz', 'Exynos 1480', '5000mAh', 30),
('PT-SS-A35', 'Samsung Galaxy A35 5G', 'samsung-galaxy-a35-5g-pt-ss-a35', 'Samsung', 'Điện thoại', 'Màn hình nốt ruồi hiện đại, pin 5000mAh bền bỉ cả ngày.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 7690000, 6400000, '8GB', '128GB', '6.6 inch Super AMOLED 120Hz', 'Exynos 1380', '5000mAh', 35),
('PT-SS-A16', 'Samsung Galaxy A16 5G', 'samsung-galaxy-a16-5g-pt-ss-a16', 'Samsung', 'Điện thoại', 'Hỗ trợ cập nhật phần mềm lâu dài, màn hình rộng sắc nét.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 5990000, 4900000, '8GB', '128GB', '6.7 inch Super AMOLED 90Hz', 'MediaTek Dimensity 6300', '5000mAh', 40),
('PT-GG-P9PXL', 'Google Pixel 9 Pro XL', 'google-pixel-9-pro-xl-pt-gg-p9pxl', 'Google', 'Điện thoại', 'Trải nghiệm Android thuần mượt mà cùng trí tuệ nhân tạo Gemini tích hợp sâu.', 'https://images.pexels.com/photos/34147387/pexels-photo-34147387/free-photo-of-minimalist-smartphone-mockup-with-indoor-greenery.jpeg', 27990000, 24000000, '16GB', '256GB', '6.8 inch Super Actua OLED 120Hz', 'Google Tensor G4', '5060mAh', 6),
('PT-GG-P9', 'Google Pixel 9', 'google-pixel-9-pt-gg-p9', 'Google', 'Điện thoại', 'Camera thuật toán AI đỉnh cao, thiết kế thanh camera mới độc đáo.', 'https://images.pexels.com/photos/19217226/pexels-photo-19217226/free-photo-of-furniture-on-a-phone-screen.jpeg?cs=tinysrgb&dpr=1&w=500', 19990000, 17000000, '12GB', '128GB', '6.3 inch OLED 120Hz', 'Google Tensor G4', '4700mAh', 8),
('PT-OP-13', 'OnePlus 13', 'oneplus-13-pt-op-13', 'OnePlus', 'Điện thoại', 'Tốc độ siêu nhanh với OxygenOS mượt mà và sạc nhanh 100W.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 21490000, 18500000, '16GB', '512GB', '6.82 inch LTPO OLED 120Hz', 'Snapdragon 8 Elite', '6000mAh', 10),
('PT-OP-13R', 'OnePlus 13R', 'oneplus-13r-pt-op-13r', 'OnePlus', 'Điện thoại', 'Flagship killer đích thực với hiệu năng chơi game ổn định.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 14490000, 12200000, '12GB', '256GB', '6.78 inch AMOLED 120Hz', 'Snapdragon 8 Gen 3', '6000mAh', 14),
('PT-XM-RMN14P', 'Redmi Note 14 Pro+ 5G', 'redmi-note-14-pro-5g-pt-xm-rmn14p', 'Xiaomi', 'Điện thoại', 'Camera 200MP sắc nét, sạc nhanh 120W và chuẩn kháng nước IP68.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 10990000, 9100000, '12GB', '256GB', '6.67 inch AMOLED 120Hz', 'Snapdragon 7s Gen 3', '5110mAh', 25),
('PT-XM-RMN14', 'Redmi Note 14 5G', 'redmi-note-14-5g-pt-xm-rmn14', 'Xiaomi', 'Điện thoại', 'Màn hình OLED rực rỡ, loa kép sống động trong tầm giá dễ chịu.', 'https://images.pexels.com/photos/34147387/pexels-photo-34147387/free-photo-of-minimalist-smartphone-mockup-with-indoor-greenery.jpeg', 6490000, 5200000, '8GB', '128GB', '6.67 inch AMOLED 120Hz', 'MediaTek Dimensity 7025 Ultra', '5110mAh', 32),
('PT-XM-PCX7P', 'POCO X7 Pro', 'poco-x7-pro-pt-xm-pcx7p', 'Xiaomi', 'Điện thoại', 'Cấu hình vô đối trong tầm giá dành cho game thủ di động.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 9990000, 8300000, '12GB', '256GB', '6.67 inch AMOLED 120Hz', 'MediaTek Dimensity 8400 Ultra', '6000mAh', 18),
('PT-RL-GT7P', 'Realme GT 7 Pro', 'realme-gt-7-pro-pt-rl-gt7p', 'Realme', 'Điện thoại', 'Pin siêu khủng 6500mAh đi kèm sạc nhanh 120W và màn hình siêu sáng.', 'https://images.pexels.com/photos/17518760/pexels-photo-17518760/free-photo-of-close-up-of-an-iphone.jpeg', 17990000, 15200000, '12GB', '512GB', '6.78 inch LTPO OLED 120Hz', 'Snapdragon 8 Elite', '6500mAh', 9),
('PT-RL-13P', 'Realme 13 Pro+ 5G', 'realme-13-pro-5g-pt-rl-13p', 'Realme', 'Điện thoại', 'Mặt lưng lấy cảm hứng từ tranh Monet cùng ống kính tiềm vọng Sony.', 'https://images.pexels.com/photos/17518760/pexels-photo-17518760/free-photo-of-close-up-of-an-iphone.jpeg', 12490000, 10300000, '12GB', '256GB', '6.7 inch OLED 120Hz', 'Snapdragon 7s Gen 2', '5200mAh', 14),
('PT-AS-ROG9', 'ASUS ROG Phone 9 Pro', 'asus-rog-phone-9-pro-pt-as-rog9', 'ASUS', 'Điện thoại', 'Gaming phone đỉnh cao với màn hình 185Hz và nút AirTrigger cảm ứng.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 29990000, 26000000, '16GB', '512GB', '6.78 inch LTPO AMOLED 185Hz', 'Snapdragon 8 Elite', '5800mAh', 5),
('PT-AS-ZF11U', 'ASUS Zenfone 11 Ultra', 'asus-zenfone-11-ultra-pt-as-zf11u', 'ASUS', 'Điện thoại', 'Camera gimbal chống rung 6 trục, giữ lại jack tai nghe 3.5mm.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 20990000, 18000000, '12GB', '256GB', '6.78 inch AMOLED 144Hz', 'Snapdragon 8 Gen 3', '5500mAh', 6),
('PT-HN-M7P', 'HONOR Magic7 Pro', 'honor-magic7-pro-pt-hn-m7p', 'HONOR', 'Điện thoại', 'Nhận diện khuôn mặt 3D an toàn và công nghệ màn hình bảo vệ mắt.', 'https://images.pexels.com/photos/32162277/pexels-photo-32162277/free-photo-of-close-up-of-smartphone-camera-lenses.jpeg', 26490000, 22800000, '16GB', '512GB', '6.8 inch LTPO OLED 120Hz', 'Snapdragon 8 Elite', '5850mAh', 7),
('PT-HN-200P', 'HONOR 200 Pro', 'honor-200-pro-pt-hn-200p', 'HONOR', 'Điện thoại', 'Chế độ chụp ảnh chân dung studio hợp tác cùng Harcourt Paris.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 15990000, 13500000, '12GB', '512GB', '6.78 inch OLED 120Hz', 'Snapdragon 8s Gen 3', '5200mAh', 11),
('PT-NT-P2A', 'Nothing Phone (2a) Plus', 'nothing-phone-2a-plus-pt-nt-p2a', 'Nothing', 'Điện thoại', 'Thiết kế mặt lưng trong suốt độc đáo với hệ thống đèn Glyph.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 10990000, 9000000, '12GB', '256GB', '6.7 inch AMOLED 120Hz', 'MediaTek Dimensity 7350 Pro', '5000mAh', 13),
('PT-SN-X1VI', 'Sony Xperia 1 VI', 'sony-xperia-1-vi-pt-sn-x1vi', 'Sony', 'Điện thoại', 'Công nghệ màn hình Bravia và ống kính zoom quang học liên tục.', 'https://images.pexels.com/photos/1334603/pexels-photo-1334603.jpeg?cs=srgb&dl=pexels-joshsorenson-1334603.jpg&fm=jpg', 31990000, 27500000, '12GB', '256GB', '6.5 inch LTPO OLED 120Hz', 'Snapdragon 8 Gen 3', '5000mAh', 4),
('PT-SN-X10VI', 'Sony Xperia 10 VI', 'sony-xperia-10-vi-pt-sn-x10vi', 'Sony', 'Điện thoại', 'Trọng lượng siêu nhẹ chỉ 164g, thiết kế chuẩn tỷ lệ điện ảnh 21:9.', 'https://images.pexels.com/photos/8004098/pexels-photo-8004098.jpeg', 11490000, 9600000, '8GB', '128GB', '6.1 inch OLED 60Hz', 'Snapdragon 6 Gen 1', '5000mAh', 9),
('PT-NU-Z70U', 'Nubia Z70 Ultra', 'nubia-z70-ultra-pt-nu-z70u', 'Nubia', 'Điện thoại', 'Màn hình tràn viền thực thụ không khuyết điểm với camera ẩn dưới màn hình.', 'https://images.pexels.com/photos/17518760/pexels-photo-17518760/free-photo-of-close-up-of-an-iphone.jpeg', 21990000, 18800000, '16GB', '512GB', '6.85 inch AMOLED 144Hz', 'Snapdragon 8 Elite', '6150mAh', 6),
('PT-NU-RM10P', 'RedMagic 10 Pro', 'redmagic-10-pro-pt-nu-rm10p', 'Nubia', 'Điện thoại', 'Tích hợp quạt tản nhiệt vật lý và pin dung lượng cực đại 7050mAh.', 'https://images.pexels.com/photos/16812192/pexels-photo-16812192.jpeg?cs=srgb&dl=pexels-xtrovarts-16812192.jpg&fm=jpg', 23990000, 20500000, '16GB', '512GB', '6.85 inch AMOLED 144Hz', 'Snapdragon 8 Elite', '7050mAh', 5),
('PT-OP-A3P', 'OPPO A3 Pro 5G', 'oppo-a3-pro-5g-pt-op-a3p', 'OPPO', 'Điện thoại', 'Độ bền chuẩn quân đội chống va đập toàn diện 360 độ.', 'https://images.pexels.com/photos/19217226/pexels-photo-19217226/free-photo-of-furniture-on-a-phone-screen.jpeg?cs=tinysrgb&dpr=1&w=500', 7490000, 6100000, '8GB', '256GB', '6.67 inch LCD 120Hz', 'MediaTek Dimensity 6300', '5100mAh', 28),
('PT-VV-Y28', 'Vivo Y28', 'vivo-y28-pt-vv-y28', 'Vivo', 'Điện thoại', 'Pin khủng 6000mAh, loa kép âm lượng lớn 300%.', 'https://images.pexels.com/photos/34147387/pexels-photo-34147387/free-photo-of-minimalist-smartphone-mockup-with-indoor-greenery.jpeg', 5290000, 4300000, '8GB', '128GB', '6.68 inch LCD 90Hz', 'MediaTek Helio G85', '6000mAh', 35),
('PT-XM-RM14C', 'Redmi 14C', 'redmi-14c-pt-xm-rm14c', 'Xiaomi', 'Điện thoại', 'Màn hình cực lớn 120Hz trong phân khúc phổ thông, cụm camera tròn nổi bật.', 'https://images.pexels.com/photos/19800760/pexels-photo-19800760/free-photo-of-modern-smartphone-in-studio.jpeg', 3490000, 2800000, '4GB', '128GB', '6.88 inch LCD 120Hz', 'MediaTek Helio G81 Ultra', '5160mAh', 45);

CREATE TEMPORARY TABLE tmp_import_variants (
    product_sku VARCHAR(100) NOT NULL,
    variant_sku VARCHAR(255) NOT NULL,
    color VARCHAR(60) NOT NULL,
    storage VARCHAR(16) NOT NULL,
    price BIGINT NOT NULL,
    opening_stock INT NOT NULL,
    PRIMARY KEY (product_sku, color, storage),
    UNIQUE KEY uq_tmp_variant_sku (variant_sku)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO tmp_import_variants (product_sku, variant_sku, color, storage, price, opening_stock) VALUES
('PT-XM-15U', 'PT-XM-15U-DEN-CO-DIEN', 'Đen Cổ Điển', '512GB', 25490000, 4),
('PT-XM-15U', 'PT-XM-15U-BAC-ANH-KIM', 'Bạc Ánh Kim', '512GB', 25490000, 0),
('PT-XM-15U', 'PT-XM-15U-XANH-LUC', 'Xanh Lục', '512GB', 25490000, 0),
('PT-AP-16PM', 'PT-AP-16PM-TITAN-TU-NHIEN', 'Titan Tự Nhiên', '256GB', 34990000, 12),
('PT-AP-16PM', 'PT-AP-16PM-TITAN-SA-MAC', 'Titan Sa Mạc', '256GB', 34990000, 0),
('PT-AP-16PM', 'PT-AP-16PM-TITAN-DEN', 'Titan Đen', '256GB', 34990000, 0),
('PT-AP-16PM', 'PT-AP-16PM-TITAN-TRANG', 'Titan Trắng', '256GB', 34990000, 0),
('PT-AP-16P', 'PT-AP-16P-TITAN-SA-MAC', 'Titan Sa Mạc', '128GB', 28990000, 15),
('PT-AP-16P', 'PT-AP-16P-TITAN-TU-NHIEN', 'Titan Tự Nhiên', '128GB', 28990000, 0),
('PT-AP-16P', 'PT-AP-16P-TITAN-DEN', 'Titan Đen', '128GB', 28990000, 0),
('PT-AP-16', 'PT-AP-16-XANH-LUU-LY', 'Xanh Lưu Ly', '128GB', 22990000, 20),
('PT-AP-16', 'PT-AP-16-XANH-MONG-KET', 'Xanh Mòng Két', '128GB', 22990000, 0),
('PT-AP-16', 'PT-AP-16-HONG', 'Hồng', '128GB', 22990000, 0),
('PT-AP-16', 'PT-AP-16-TRANG', 'Trắng', '128GB', 22990000, 0),
('PT-AP-16', 'PT-AP-16-DEN', 'Đen', '128GB', 22990000, 0),
('PT-AP-16PL', 'PT-AP-16PL-DEN', 'Đen', '256GB', 28990000, 8),
('PT-AP-16PL', 'PT-AP-16PL-TRANG', 'Trắng', '256GB', 28990000, 0),
('PT-AP-16PL', 'PT-AP-16PL-XANH-LUU-LY', 'Xanh Lưu Ly', '256GB', 28990000, 0),
('PT-AP-16PL', 'PT-AP-16PL-HONG', 'Hồng', '256GB', 28990000, 0),
('PT-SS-S25U', 'PT-SS-S25U-XAM-TITAN', 'Xám Titan', '512GB', 33990000, 10),
('PT-SS-S25U', 'PT-SS-S25U-DEN-TITAN', 'Đen Titan', '512GB', 33990000, 0),
('PT-SS-S25U', 'PT-SS-S25U-BAC-TITAN', 'Bạc Titan', '512GB', 33990000, 0),
('PT-SS-S25U', 'PT-SS-S25U-XANH-TITAN', 'Xanh Titan', '512GB', 33990000, 0),
('PT-SS-S25P', 'PT-SS-S25P-XANH-BANG', 'Xanh Băng', '256GB', 26990000, 9),
('PT-SS-S25P', 'PT-SS-S25P-BAC', 'Bạc', '256GB', 26990000, 0),
('PT-SS-S25P', 'PT-SS-S25P-XANH-NAVY', 'Xanh Navy', '256GB', 26990000, 0),
('PT-SS-S25P', 'PT-SS-S25P-XANH-LA', 'Xanh Lá', '256GB', 26990000, 0),
('PT-SS-S25', 'PT-SS-S25-XANH-NAVY', 'Xanh Navy', '256GB', 22990000, 14),
('PT-SS-S25', 'PT-SS-S25-XANH-BANG', 'Xanh Băng', '256GB', 22990000, 0),
('PT-SS-S25', 'PT-SS-S25-BAC', 'Bạc', '256GB', 22990000, 0),
('PT-SS-S25', 'PT-SS-S25-XANH-LA', 'Xanh Lá', '256GB', 22990000, 0),
('PT-SS-ZF6', 'PT-SS-ZF6-XAM-METAL', 'Xám Metal', '512GB', 43990000, 5),
('PT-SS-ZF6', 'PT-SS-ZF6-HONG-ROSE', 'Hồng Rose', '512GB', 43990000, 0),
('PT-SS-ZF6', 'PT-SS-ZF6-XANH-NAVY', 'Xanh Navy', '512GB', 43990000, 0),
('PT-SS-ZFL6', 'PT-SS-ZFL6-VANG', 'Vàng', '256GB', 26990000, 11),
('PT-SS-ZFL6', 'PT-SS-ZFL6-XANH-MINT', 'Xanh Mint', '256GB', 26990000, 0),
('PT-SS-ZFL6', 'PT-SS-ZFL6-XAM-METAL', 'Xám Metal', '256GB', 26990000, 0),
('PT-SS-ZFL6', 'PT-SS-ZFL6-XANH-DA-TROI', 'Xanh Da Trời', '256GB', 26990000, 0),
('PT-XM-15P', 'PT-XM-15P-XAM-DA', 'Xám Đá', '512GB', 21990000, 7),
('PT-XM-15P', 'PT-XM-15P-TRANG', 'Trắng', '512GB', 21990000, 0),
('PT-XM-15P', 'PT-XM-15P-XANH-LUC', 'Xanh Lục', '512GB', 21990000, 0),
('PT-XM-15', 'PT-XM-15-TRANG', 'Trắng', '256GB', 17990000, 18),
('PT-XM-15', 'PT-XM-15-DEN', 'Đen', '256GB', 17990000, 0),
('PT-XM-15', 'PT-XM-15-XANH-LUC', 'Xanh Lục', '256GB', 17990000, 0),
('PT-XM-15', 'PT-XM-15-TIM', 'Tím', '256GB', 17990000, 0),
('PT-XM-14T', 'PT-XM-14T-XAM-TITAN', 'Xám Titan', '512GB', 16990000, 13),
('PT-XM-14T', 'PT-XM-14T-XANH-TITAN', 'Xanh Titan', '512GB', 16990000, 0),
('PT-XM-14T', 'PT-XM-14T-DEN-TITAN', 'Đen Titan', '512GB', 16990000, 0),
('PT-OP-FX8U', 'PT-OP-FX8U-DEN', 'Đen', '512GB', 26990000, 6),
('PT-OP-FX8U', 'PT-OP-FX8U-TRANG', 'Trắng', '512GB', 26990000, 0),
('PT-OP-FX8U', 'PT-OP-FX8U-HONG-PHAN', 'Hồng Phấn', '512GB', 26990000, 0),
('PT-OP-FX8', 'PT-OP-FX8-XAM-TINH-TU', 'Xám Tinh Tú', '256GB', 22990000, 10),
('PT-OP-FX8', 'PT-OP-FX8-DEN-KHONG-GIAN', 'Đen Không Gian', '256GB', 22990000, 0),
('PT-OP-FN3', 'PT-OP-FN3-VANG', 'Vàng', '256GB', 19990000, 7),
('PT-OP-FN3', 'PT-OP-FN3-HONG', 'Hồng', '256GB', 19990000, 0),
('PT-OP-FN3', 'PT-OP-FN3-DEN', 'Đen', '256GB', 19990000, 0),
('PT-OP-R13P', 'PT-OP-R13P-TIM-BUOM', 'Tím Bướm', '512GB', 18990000, 12),
('PT-OP-R13P', 'PT-OP-R13P-XAM-THAN', 'Xám Than', '512GB', 18990000, 0),
('PT-OP-R13', 'PT-OP-R13-XANH-DUONG', 'Xanh Dương', '256GB', 14990000, 16),
('PT-OP-R13', 'PT-OP-R13-TRANG', 'Trắng', '256GB', 14990000, 0),
('PT-OP-R13', 'PT-OP-R13-TIM', 'Tím', '256GB', 14990000, 0),
('PT-VV-X200P', 'PT-VV-X200P-XANH-TITAN', 'Xanh Titan', '512GB', 24990000, 5),
('PT-VV-X200P', 'PT-VV-X200P-XAM', 'Xám', '512GB', 24990000, 0),
('PT-VV-X200P', 'PT-VV-X200P-DEN', 'Đen', '512GB', 24990000, 0),
('PT-VV-X200P', 'PT-VV-X200P-TRANG', 'Trắng', '512GB', 24990000, 0),
('PT-VV-X200', 'PT-VV-X200-TRANG-ANH-TRANG', 'Trắng Ánh Trăng', '256GB', 18990000, 8),
('PT-VV-X200', 'PT-VV-X200-DEN', 'Đen', '256GB', 18990000, 0),
('PT-VV-X200', 'PT-VV-X200-XANH', 'Xanh', '256GB', 18990000, 0),
('PT-VV-V40', 'PT-VV-V40-TIM-BAC', 'Tím Bạc', '256GB', 12990000, 14),
('PT-VV-V40', 'PT-VV-V40-XANH', 'Xanh', '256GB', 12990000, 0),
('PT-VV-V40', 'PT-VV-V40-DEN', 'Đen', '256GB', 12990000, 0),
('PT-AP-15PM', 'PT-AP-15PM-TITAN-DEN', 'Titan Đen', '256GB', 29490000, 9),
('PT-AP-15PM', 'PT-AP-15PM-TITAN-TU-NHIEN', 'Titan Tự Nhiên', '256GB', 29490000, 0),
('PT-AP-15PM', 'PT-AP-15PM-TITAN-XANH', 'Titan Xanh', '256GB', 29490000, 0),
('PT-AP-15PM', 'PT-AP-15PM-TITAN-TRANG', 'Titan Trắng', '256GB', 29490000, 0),
('PT-AP-15', 'PT-AP-15-HONG', 'Hồng', '128GB', 19490000, 22),
('PT-AP-15', 'PT-AP-15-XANH-DUONG', 'Xanh Dương', '128GB', 19490000, 0),
('PT-AP-15', 'PT-AP-15-XANH-LA', 'Xanh Lá', '128GB', 19490000, 0),
('PT-AP-15', 'PT-AP-15-VANG', 'Vàng', '128GB', 19490000, 0),
('PT-AP-15', 'PT-AP-15-DEN', 'Đen', '128GB', 19490000, 0),
('PT-AP-14', 'PT-AP-14-TRANG-ANH-SAO', 'Trắng Ánh Sao', '128GB', 15990000, 17),
('PT-AP-14', 'PT-AP-14-DEN-NUA-DEM', 'Đen Nửa Đêm', '128GB', 15990000, 0),
('PT-AP-14', 'PT-AP-14-TIM', 'Tím', '128GB', 15990000, 0),
('PT-AP-14', 'PT-AP-14-XANH', 'Xanh', '128GB', 15990000, 0),
('PT-AP-13', 'PT-AP-13-DEN', 'Đen', '128GB', 13490000, 25),
('PT-AP-13', 'PT-AP-13-TRANG', 'Trắng', '128GB', 13490000, 0),
('PT-AP-13', 'PT-AP-13-XANH-LA', 'Xanh Lá', '128GB', 13490000, 0),
('PT-AP-13', 'PT-AP-13-HONG', 'Hồng', '128GB', 13490000, 0),
('PT-SS-S24U', 'PT-SS-S24U-VANG-TITAN', 'Vàng Titan', '256GB', 27490000, 10),
('PT-SS-S24U', 'PT-SS-S24U-XAM-TITAN', 'Xám Titan', '256GB', 27490000, 0),
('PT-SS-S24U', 'PT-SS-S24U-DEN-TITAN', 'Đen Titan', '256GB', 27490000, 0),
('PT-SS-S24U', 'PT-SS-S24U-TIM-TITAN', 'Tím Titan', '256GB', 27490000, 0),
('PT-SS-A55', 'PT-SS-A55-XANH-ICEBLUE', 'Xanh Iceblue', '128GB', 9490000, 30),
('PT-SS-A55', 'PT-SS-A55-XANH-NAVY', 'Xanh Navy', '128GB', 9490000, 0),
('PT-SS-A55', 'PT-SS-A55-TIM-LILAC', 'Tím Lilac', '128GB', 9490000, 0),
('PT-SS-A35', 'PT-SS-A35-XANH-NAVY', 'Xanh Navy', '128GB', 7690000, 35),
('PT-SS-A35', 'PT-SS-A35-XANH-ICEBLUE', 'Xanh Iceblue', '128GB', 7690000, 0),
('PT-SS-A35', 'PT-SS-A35-VANG', 'Vàng', '128GB', 7690000, 0),
('PT-SS-A16', 'PT-SS-A16-DEN', 'Đen', '128GB', 5990000, 40),
('PT-SS-A16', 'PT-SS-A16-XANH-NHAT', 'Xanh Nhạt', '128GB', 5990000, 0),
('PT-SS-A16', 'PT-SS-A16-VANG', 'Vàng', '128GB', 5990000, 0),
('PT-GG-P9PXL', 'PT-GG-P9PXL-XAM-HAZEL', 'Xám Hazel', '256GB', 27990000, 6),
('PT-GG-P9PXL', 'PT-GG-P9PXL-TRANG-SU', 'Trắng Sứ', '256GB', 27990000, 0),
('PT-GG-P9PXL', 'PT-GG-P9PXL-DEN-OBSIDIAN', 'Đen Obsidian', '256GB', 27990000, 0),
('PT-GG-P9PXL', 'PT-GG-P9PXL-HONG', 'Hồng', '256GB', 27990000, 0),
('PT-GG-P9', 'PT-GG-P9-XANH-WINTERGREEN', 'Xanh Wintergreen', '128GB', 19990000, 8),
('PT-GG-P9', 'PT-GG-P9-HONG-PEONY', 'Hồng Peony', '128GB', 19990000, 0),
('PT-GG-P9', 'PT-GG-P9-TRANG', 'Trắng', '128GB', 19990000, 0),
('PT-GG-P9', 'PT-GG-P9-DEN', 'Đen', '128GB', 19990000, 0),
('PT-OP-13', 'PT-OP-13-XANH-DUONG', 'Xanh Dương', '512GB', 21490000, 10),
('PT-OP-13', 'PT-OP-13-TRANG', 'Trắng', '512GB', 21490000, 0),
('PT-OP-13', 'PT-OP-13-DEN', 'Đen', '512GB', 21490000, 0),
('PT-OP-13R', 'PT-OP-13R-BAC', 'Bạc', '256GB', 14490000, 14),
('PT-OP-13R', 'PT-OP-13R-DEN', 'Đen', '256GB', 14490000, 0),
('PT-XM-RMN14P', 'PT-XM-RMN14P-TIM-LAVENDER', 'Tím Lavender', '256GB', 10990000, 25),
('PT-XM-RMN14P', 'PT-XM-RMN14P-XANH-BANG', 'Xanh Băng', '256GB', 10990000, 0),
('PT-XM-RMN14P', 'PT-XM-RMN14P-DEN', 'Đen', '256GB', 10990000, 0),
('PT-XM-RMN14', 'PT-XM-RMN14-XANH-LA', 'Xanh Lá', '128GB', 6490000, 32),
('PT-XM-RMN14', 'PT-XM-RMN14-TIM', 'Tím', '128GB', 6490000, 0),
('PT-XM-RMN14', 'PT-XM-RMN14-DEN', 'Đen', '128GB', 6490000, 0),
('PT-XM-PCX7P', 'PT-XM-PCX7P-VANG-DEN', 'Vàng Đen', '256GB', 9990000, 18),
('PT-XM-PCX7P', 'PT-XM-PCX7P-DEN', 'Đen', '256GB', 9990000, 0),
('PT-XM-PCX7P', 'PT-XM-PCX7P-XANH-LA', 'Xanh Lá', '256GB', 9990000, 0),
('PT-RL-GT7P', 'PT-RL-GT7P-CAM-SAO-HOA', 'Cam Sao Hỏa', '512GB', 17990000, 9),
('PT-RL-GT7P', 'PT-RL-GT7P-XAM-TITAN', 'Xám Titan', '512GB', 17990000, 0),
('PT-RL-13P', 'PT-RL-13P-VANG-MONET', 'Vàng Monet', '256GB', 12490000, 14),
('PT-RL-13P', 'PT-RL-13P-XANH-LUC', 'Xanh Lục', '256GB', 12490000, 0),
('PT-AS-ROG9', 'PT-AS-ROG9-DEN-PHANTOM', 'Đen Phantom', '512GB', 29990000, 5),
('PT-AS-ZF11U', 'PT-AS-ZF11U-XANH-SKYLINE', 'Xanh Skyline', '256GB', 20990000, 6),
('PT-AS-ZF11U', 'PT-AS-ZF11U-DEN', 'Đen', '256GB', 20990000, 0),
('PT-AS-ZF11U', 'PT-AS-ZF11U-XAM', 'Xám', '256GB', 20990000, 0),
('PT-AS-ZF11U', 'PT-AS-ZF11U-CAM', 'Cam', '256GB', 20990000, 0),
('PT-HN-M7P', 'PT-HN-M7P-XAM-ANH-TRANG', 'Xám Ánh Trăng', '512GB', 26490000, 7),
('PT-HN-M7P', 'PT-HN-M7P-DEN', 'Đen', '512GB', 26490000, 0),
('PT-HN-M7P', 'PT-HN-M7P-XANH', 'Xanh', '512GB', 26490000, 0),
('PT-HN-200P', 'PT-HN-200P-XANH-DAI-DUONG', 'Xanh Đại Dương', '512GB', 15990000, 11),
('PT-HN-200P', 'PT-HN-200P-TRANG', 'Trắng', '512GB', 15990000, 0),
('PT-HN-200P', 'PT-HN-200P-DEN', 'Đen', '512GB', 15990000, 0),
('PT-NT-P2A', 'PT-NT-P2A-XAM-KIM-LOAI', 'Xám Kim Loại', '256GB', 10990000, 13),
('PT-NT-P2A', 'PT-NT-P2A-DEN', 'Đen', '256GB', 10990000, 0),
('PT-SN-X1VI', 'PT-SN-X1VI-DEN', 'Đen', '256GB', 31990000, 4),
('PT-SN-X1VI', 'PT-SN-X1VI-BAC', 'Bạc', '256GB', 31990000, 0),
('PT-SN-X1VI', 'PT-SN-X1VI-XANH-KHAKI', 'Xanh Khaki', '256GB', 31990000, 0),
('PT-SN-X10VI', 'PT-SN-X10VI-TRANG', 'Trắng', '128GB', 11490000, 9),
('PT-SN-X10VI', 'PT-SN-X10VI-XANH', 'Xanh', '128GB', 11490000, 0),
('PT-SN-X10VI', 'PT-SN-X10VI-DEN', 'Đen', '128GB', 11490000, 0),
('PT-NU-Z70U', 'PT-NU-Z70U-VANG-HO-PHACH', 'Vàng Hổ Phách', '512GB', 21990000, 6),
('PT-NU-Z70U', 'PT-NU-Z70U-DEN', 'Đen', '512GB', 21990000, 0),
('PT-NU-Z70U', 'PT-NU-Z70U-XANH-STARRY-NIGHT', 'Xanh Starry Night', '512GB', 21990000, 0),
('PT-NU-RM10P', 'PT-NU-RM10P-BAC-TRONG-SUOT', 'Bạc Trong Suốt', '512GB', 23990000, 5),
('PT-NU-RM10P', 'PT-NU-RM10P-DEN-TRONG-SUOT', 'Đen Trong Suốt', '512GB', 23990000, 0),
('PT-OP-A3P', 'PT-OP-A3P-TIM-ANH-TRANG', 'Tím Ánh Trăng', '256GB', 7490000, 28),
('PT-OP-A3P', 'PT-OP-A3P-DEN', 'Đen', '256GB', 7490000, 0),
('PT-VV-Y28', 'PT-VV-Y28-CAM-ANH-DUONG', 'Cam Ánh Dương', '128GB', 5290000, 35),
('PT-VV-Y28', 'PT-VV-Y28-XANH-LUC', 'Xanh Lục', '128GB', 5290000, 0),
('PT-XM-RM14C', 'PT-XM-RM14C-XANH-ANH-SAO', 'Xanh Ánh Sao', '128GB', 3490000, 45),
('PT-XM-RM14C', 'PT-XM-RM14C-DEN', 'Đen', '128GB', 3490000, 0),
('PT-XM-RM14C', 'PT-XM-RM14C-XANH-LA', 'Xanh Lá', '128GB', 3490000, 0);

START TRANSACTION;

INSERT IGNORE INTO brands (name, slug, is_active, created_at, updated_at) VALUES
('Apple', 'apple', 1, NOW(), NOW()),
('ASUS', 'asus', 1, NOW(), NOW()),
('Google', 'google', 1, NOW(), NOW()),
('HONOR', 'honor', 1, NOW(), NOW()),
('Nothing', 'nothing', 1, NOW(), NOW()),
('Nubia', 'nubia', 1, NOW(), NOW()),
('OnePlus', 'oneplus', 1, NOW(), NOW()),
('OPPO', 'oppo', 1, NOW(), NOW()),
('Realme', 'realme', 1, NOW(), NOW()),
('Samsung', 'samsung', 1, NOW(), NOW()),
('Sony', 'sony', 1, NOW(), NOW()),
('Vivo', 'vivo', 1, NOW(), NOW()),
('Xiaomi', 'xiaomi', 1, NOW(), NOW());

INSERT IGNORE INTO categories (name, slug, parent_id, is_active, created_at, updated_at) SELECT 'Điện thoại', 'dien-thoai', NULL, 1, NOW(), NOW() WHERE NOT EXISTS (SELECT 1 FROM categories WHERE name = 'Điện thoại');

INSERT IGNORE INTO products (brand_id, category_id, sku, name, slug, description, image_url, price, cost, ram, storage, screen, cpu, battery, is_active, created_at, updated_at)
SELECT b.id, c.id, src.sku, src.name, src.product_slug, src.description, src.image_url, src.price, src.cost, src.ram, src.storage, src.screen, src.cpu, src.battery, 1, NOW(), NOW()
FROM tmp_import_products src
JOIN brands b ON b.name = src.brand_name
JOIN categories c ON c.name = src.category_name;
SET @import_products_added = ROW_COUNT();

INSERT IGNORE INTO product_variants (product_id, sku, color, storage, price, is_active, created_at, updated_at)
SELECT p.id, src.variant_sku, src.color, src.storage, src.price, 1, NOW(), NOW()
FROM tmp_import_variants src
JOIN products p ON p.sku = src.product_sku;
SET @import_variants_added = ROW_COUNT();

CREATE TEMPORARY TABLE tmp_import_new_inventory AS
SELECT pv.id AS variant_id, src.opening_stock
FROM tmp_import_variants src
JOIN products p ON p.sku = src.product_sku
JOIN product_variants pv ON pv.product_id = p.id AND pv.color = src.color AND pv.storage = src.storage
LEFT JOIN inventories i ON i.variant_id = pv.id
WHERE i.variant_id IS NULL;
ALTER TABLE tmp_import_new_inventory ADD PRIMARY KEY (variant_id);

INSERT IGNORE INTO inventories (variant_id, on_hand, reserved, created_at, updated_at)
SELECT variant_id, opening_stock, 0, NOW(), NOW() FROM tmp_import_new_inventory;
SET @import_inventory_rows_added = ROW_COUNT();

INSERT INTO inventory_transactions (variant_id, user_id, quantity_delta, balance_after, reason, reference, created_at, updated_at)
SELECT variant_id, NULL, opening_stock, opening_stock, 'opening', 'json-import', NOW(), NOW()
FROM tmp_import_new_inventory
WHERE opening_stock > 0;
SET @import_opening_units_added = (SELECT COALESCE(SUM(opening_stock), 0) FROM tmp_import_new_inventory WHERE opening_stock > 0);

COMMIT;

SELECT
    (SELECT COUNT(*) FROM tmp_import_products) AS input_products,
    @import_products_added AS products_added,
    (SELECT COUNT(*) FROM tmp_import_products src LEFT JOIN products p ON p.sku = src.sku WHERE p.id IS NULL) AS products_missing,
    (SELECT COUNT(*) FROM tmp_import_variants) AS input_variants,
    @import_variants_added AS variants_added,
    (SELECT COUNT(*) FROM tmp_import_variants src JOIN products p ON p.sku = src.product_sku LEFT JOIN product_variants pv ON pv.product_id = p.id AND pv.color = src.color AND pv.storage = src.storage WHERE pv.id IS NULL) AS variants_missing,
    @import_inventory_rows_added AS inventory_rows_added,
    @import_opening_units_added AS opening_stock_units_added;

DROP TEMPORARY TABLE IF EXISTS tmp_import_new_inventory;
DROP TEMPORARY TABLE IF EXISTS tmp_import_variants;
DROP TEMPORARY TABLE IF EXISTS tmp_import_products;
