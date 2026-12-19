-- Cập nhật image_url cho các sản phẩm theo SKU.
-- Các SKU chưa tồn tại trong bảng products sẽ không bị thêm mới.
START TRANSACTION;

-- === 1. APPLE (iPhone 13, 14, 15, 16, 17 series) ===
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/2025/09/iPhone-17-Pro-Max-1024x691.png' WHERE `sku` = 'PT-AP-17PM';
UPDATE `products` SET `image_url` = 'https://www.apple.com/newsroom/images/2025/09/apple-debuts-iphone-17/tile/Apple-iPhone-17-hero-250909-lp.jpg.news_app_ed.jpg' WHERE `sku` = 'PT-AP-17';
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/drafts/post-178568/Apple-iPhone-16-Pro-Max_featured-image-packshot-review.png' WHERE `sku` IN ('PTTKHT-IP16PM-256', 'PT-AP-16PM', 'PT-AP-16P', 'PT-AP-15PM');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-179164/Apple-iPhone-16_featured-image-packshot-review.png' WHERE `sku` IN ('PTTKHT-IP16-128', 'PT-AP-16', 'PT-AP-16PL');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-157904/Apple-iPhone-15_-blue_featured-image-packshot-review-1024x691.jpg' WHERE `sku` IN ('PTTKHT-IP15-128', 'PT-AP-15');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-125834/Apple-iPhone-14_FINAL_featured-image-packshot-review.jpg' WHERE `sku` = 'PT-AP-14';
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/drafts/post-97844/Apple-iphone-13-mini-featured-image-packshot-review-Recovered-Recovered.jpg' WHERE `sku` = 'PT-AP-13';

-- === 2. SAMSUNG (S24/S25/S26, Z Fold/Flip, A16/A35/A55/A56) ===
UPDATE `products` SET `image_url` = 'https://api.samsungmobilepress.com/api/v1/file/A2E8DB0F3E32B9E45A39A992AD1DB10AD80349B3704D087A5C1C926B8943BA4F72DE164428966481199315E4D09E57ACFB1A94C08447CA1900D955A62ECEA7D8CB85D2DCC694A9CB13D8AFD891A9503FAD78F474C1B1ECC4F961453296493ECEE974FAAFC697D99CB04AE39D44B89C14F8F3939816DD3FAF488CBDE7D487FB0EFDD65072EA19ED5CA6723AAE960995E9CD4AF5C2D96E05F7BD04396C6CC88A0B' WHERE `sku` IN ('PT-SS-S26U', 'PTTKHT-SSS25U-256', 'PT-SS-S25U', 'PT-SS-S24U');
UPDATE `products` SET `image_url` = 'https://api.samsungmobilepress.com/api/v1/file/7C9F7E22A1B734A51C90DF916818E4A1E872BEB8B59186A545E2FF920FD67973FF2D1A4575EB8B3577FC217687684A523571EBCFA56653D775AF62445F87FF135DB7B108A02781383303CD1532BE0318F5A5370F3B6C0288CECAC8FD1838DC371E97F0045B1715DC188BD5CF52C6A3E11AE47188F06D40C1C1B6D20AA737CA2FEADF67C8C263FAF5CEB403B4BA1E5DEE' WHERE `sku` IN ('PTTKHT-SSS25-256', 'PT-SS-S25', 'PT-SS-S25P');
UPDATE `products` SET `image_url` = 'https://images.samsung.com/is/image/samsung/p6pim/ae_ar/sm-f956bzwhmea/gallery/ae-ar-galaxy-z-fold6-f956-sm-f956bzwhmea-thumb-542630179' WHERE `sku` = 'PT-SS-ZF6';
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-174937/Samsung-Galaxy-Z-Flip6_featured-image-packshot-review.jpg' WHERE `sku` = 'PT-SS-ZFL6';
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-182725/Samsung-Gaalxy-A56-featured-image-packshot-review.jpg' WHERE `sku` = 'PTTKHT-SSA56-128';
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-167690/Samsung-Galaxy-A55-5G_featured-image-packshot-review.jpg' WHERE `sku` IN ('PT-SS-A55', 'PT-SS-A35', 'PT-SS-A16');

-- === 3. XIAOMI / REDMI / POCO ===
UPDATE `products` SET `image_url` = 'https://i02.appmifile.com/869_operator_sg/19/02/2025/8ef3aa5e5645d64a9e182ecc84e8d365.png' WHERE `sku` IN ('PT-XM-15U', 'PT-XM-15P', 'PT-XM-15', 'PTTKHT-XM15-256');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-178853/Xiaomi-14T-Pro_featured-image-packshot-review.jpg' WHERE `sku` IN ('PTTKHT-XM14T-256', 'PT-XM-14T');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-181351/Xiaomi-Redmi-Note-14-Pro-Plus-5G-_Yoast-image-packshot-review-1.jpg' WHERE `sku` = 'PT-XM-RMN14P';
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-181351/Xiaomi-Redmi-Note-14-Pro-Plus-5G-_Featured-image-packshot-review-2-1024x691.jpg' WHERE `sku` IN ('PTTKHT-XMRN14-128', 'PT-XM-RMN14');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-179097/Xiaomi-Redmi-14C_featured-image-packshot-.jpg' WHERE `sku` = 'PT-XM-RM14C';
UPDATE `products` SET `image_url` = 'https://sonpixel.vn/wp-content/uploads/2026/01/xiaomi-poco-x7-pro-2.webp' WHERE `sku` = 'PT-XM-PCX7P';

-- === 4. OPPO (Find X8, Find N3 Flip, Reno13, A3/A5 Pro) ===
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-179939/Oppo-Find-X8-Pro_featured-image-packshot-review.jpg' WHERE `sku` IN ('PT-OP-X8P', 'PT-OP-FX8U', 'PT-OP-FX8');
UPDATE `products` SET `image_url` = 'https://didongmango.com/images/products/2025/09/08/large/2_1757344307.jpg' WHERE `sku` = 'PT-OP-FN3';
UPDATE `products` SET `image_url` = 'https://www.oppo.com/content/dam/oppo/product-asset-library/reno/reno13-series/en/reno13-pro/purple-grey/v1/assets/images-kv-mo-phone-bottom-s1.png' WHERE `sku` IN ('PTTKHT-OPR13F-256', 'PTTKHT-OPR13-256', 'PT-OP-R13', 'PT-OP-R13P');
UPDATE `products` SET `image_url` = 'https://img.hungmobile.vn/hungmobile-vn/2025/07/oppo-a3-pro-5g-xanh-1.png' WHERE `sku` IN ('PTTKHT-OPRA5P-256', 'PT-OP-A3P');

-- === 5. VIVO (X200 Pro, X200, V40, Y28) ===
UPDATE `products` SET `image_url` = 'https://www.themobilemarvel.com/cdn/shop/files/hero_a04a7af4-b352-4550-a0e5-5f1f5c1207fd.jpg?v=1747892485&width=416' WHERE `sku` IN ('PT-VV-X200P', 'PT-VV-X200');
UPDATE `products` SET `image_url` = 'https://eu-exstatic-vivofs.vivo.com/8Xa6evfY85lu15Pb/1718368551942/35b98c60c595887948dacf61725f50de.jpg' WHERE `sku` = 'PT-VV-V40';
UPDATE `products` SET `image_url` = 'https://asia-exstatic-vivofs.vivo.com/PSee2l50xoirPK7y/1718101630575/7d976d2d6f0c94d36a492aef745f66cd.png' WHERE `sku` = 'PT-VV-Y28';

-- === 6. CÁC HÃNG KHÁC (ASUS, Google, HONOR, Nothing, Nubia, OnePlus, Realme, Sony) ===
UPDATE `products` SET `image_url` = 'https://dlcdnwebimgs.asus.com/gain/0C812547-3EDA-4EE9-99E0-179317A468CC/w1000/h732' WHERE `sku` IN ('PT-AS-ROG9', 'PT-AS-ZF11U');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-176677/Google-Pixel-9-Pro-XL_featured-image-packshot-review-1024x691.png' WHERE `sku` IN ('PT-GG-P9PXL', 'PT-GG-P9');
UPDATE `products` SET `image_url` = 'https://www.dxomark.com/wp-content/uploads/medias/post-181381/Honor-Magic7-Pro_featured-image-packshot-review.jpg' WHERE `sku` IN ('PT-HN-M7P', 'PT-HN-200P');
UPDATE `products` SET `image_url` = 'https://media.ldlc.com/r1600/ld/products/00/06/16/53/LD0006165390.jpg' WHERE `sku` = 'PT-NT-P2A';
UPDATE `products` SET `image_url` = 'https://vn.redmagic.gg/cdn/shop/files/1_a15629cc-ba27-48bb-8d3a-f3d61d76c972_600x600.png?v=1734346571' WHERE `sku` = 'PT-NU-RM10P';
UPDATE `products` SET `image_url` = 'https://eu.nubia.com/cdn/shop/files/Z70_Ultra-black_1_01ce6138-1a15-48eb-82d5-01fce81a4ed4_600x600.png?v=1794558232' WHERE `sku` = 'PT-NU-Z70U';
UPDATE `products` SET `image_url` = 'https://oasis.opstatics.com/content/dam/oasis/page/2024/global/phones/13/specs/13-white.png' WHERE `sku` IN ('PT-OP-13', 'PT-OP-13R');
UPDATE `products` SET `image_url` = 'https://img.hungmobile.vn/hungmobile-vn/2025/07/realme-gt7-pro-cam.jpg' WHERE `sku` = 'PT-RL-GT7P';
UPDATE `products` SET `image_url` = 'https://img-prd-pim.poorvika.com/product/realme-13-pro-plus-5g-Green-512gb-12gb-ram-back-view.png' WHERE `sku` = 'PT-RL-13P';
UPDATE `products` SET `image_url` = 'https://sony.scene7.com/is/image/sonyglobalsolutions/3075_Primary_image_black-1200?$S7Product$&fmt=png-alpha' WHERE `sku` = 'PT-SN-X1VI';
UPDATE `products` SET `image_url` = 'https://sony.scene7.com/is/image/sonyglobalsolutions/3074-Product-Intro-5-M?$productIntroPlatemobile$&fmt=png-alpha' WHERE `sku` = 'PT-SN-X10VI';

COMMIT;