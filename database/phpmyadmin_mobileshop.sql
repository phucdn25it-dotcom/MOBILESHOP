-- Mobile Shop MySQL schema and starter data
-- Import this file into an empty database using phpMyAdmin.
-- Existing tables are never dropped by this script.
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS=0;


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `mobileshop` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */;

USE `mobileshop`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `activity_logs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `action` varchar(255) NOT NULL,
  `subject_type` varchar(255) DEFAULT NULL,
  `subject_id` bigint(20) unsigned DEFAULT NULL,
  `metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`metadata`)),
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `activity_logs_user_id_foreign` (`user_id`),
  KEY `activity_logs_subject_type_subject_id_index` (`subject_type`,`subject_id`),
  CONSTRAINT `activity_logs_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `auth_sessions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `token_hash` char(64) NOT NULL,
  `expires_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `revoked_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `auth_sessions_token_hash_unique` (`token_hash`),
  KEY `auth_sessions_user_id_foreign` (`user_id`),
  KEY `auth_sessions_expires_at_index` (`expires_at`),
  CONSTRAINT `auth_sessions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `brands` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `brands_name_unique` (`name`),
  UNIQUE KEY `brands_slug_unique` (`slug`)
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cache` (
  `key` varchar(255) NOT NULL,
  `value` mediumtext NOT NULL,
  `expiration` int(11) NOT NULL,
  PRIMARY KEY (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cache_locks` (
  `key` varchar(255) NOT NULL,
  `owner` varchar(255) NOT NULL,
  `expiration` int(11) NOT NULL,
  PRIMARY KEY (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `cart_items` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `cart_id` bigint(20) unsigned NOT NULL,
  `variant_id` bigint(20) unsigned NOT NULL,
  `quantity` int(11) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `cart_items_cart_id_variant_id_unique` (`cart_id`,`variant_id`),
  KEY `cart_items_variant_id_foreign` (`variant_id`),
  CONSTRAINT `cart_items_cart_id_foreign` FOREIGN KEY (`cart_id`) REFERENCES `carts` (`id`) ON DELETE CASCADE,
  CONSTRAINT `cart_items_variant_id_foreign` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `carts` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `guest_key` varchar(64) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `carts_user_id_unique` (`user_id`),
  UNIQUE KEY `carts_guest_key_unique` (`guest_key`),
  CONSTRAINT `carts_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `categories` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `parent_id` bigint(20) unsigned DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `categories_slug_unique` (`slug`),
  KEY `categories_parent_id_foreign` (`parent_id`),
  CONSTRAINT `categories_parent_id_foreign` FOREIGN KEY (`parent_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `customer_addresses` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `customer_id` bigint(20) unsigned NOT NULL,
  `recipient` varchar(255) NOT NULL,
  `phone` varchar(24) NOT NULL,
  `province` varchar(255) NOT NULL,
  `district` varchar(255) NOT NULL,
  `address_line` varchar(255) NOT NULL,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `customer_addresses_customer_id_foreign` (`customer_id`),
  CONSTRAINT `customer_addresses_customer_id_foreign` FOREIGN KEY (`customer_id`) REFERENCES `customers` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `customers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `birth_date` date DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `customers_user_id_unique` (`user_id`),
  CONSTRAINT `customers_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `failed_jobs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `uuid` varchar(255) NOT NULL,
  `connection` text NOT NULL,
  `queue` text NOT NULL,
  `payload` longtext NOT NULL,
  `exception` longtext NOT NULL,
  `failed_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `failed_jobs_uuid_unique` (`uuid`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `imeis` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `variant_id` bigint(20) unsigned NOT NULL,
  `imei` varchar(32) NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'in_stock',
  `order_item_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `imeis_imei_unique` (`imei`),
  KEY `imeis_variant_id_foreign` (`variant_id`),
  KEY `imeis_order_item_id_foreign` (`order_item_id`),
  CONSTRAINT `imeis_order_item_id_foreign` FOREIGN KEY (`order_item_id`) REFERENCES `order_items` (`id`) ON DELETE SET NULL,
  CONSTRAINT `imeis_variant_id_foreign` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `inventories` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `variant_id` bigint(20) unsigned NOT NULL,
  `on_hand` int(11) NOT NULL DEFAULT 0,
  `reserved` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `inventories_variant_id_unique` (`variant_id`),
  CONSTRAINT `inventories_variant_id_foreign` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=52 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `inventory_transactions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `variant_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `quantity_delta` int(11) NOT NULL,
  `balance_after` int(11) NOT NULL,
  `reason` varchar(255) NOT NULL,
  `reference` varchar(255) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `inventory_transactions_user_id_foreign` (`user_id`),
  KEY `inventory_transactions_variant_id_created_at_index` (`variant_id`,`created_at`),
  CONSTRAINT `inventory_transactions_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `inventory_transactions_variant_id_foreign` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=16 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `jobs` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `queue` varchar(255) NOT NULL,
  `payload` longtext NOT NULL,
  `attempts` tinyint(3) unsigned NOT NULL,
  `reserved_at` int(10) unsigned DEFAULT NULL,
  `available_at` int(10) unsigned NOT NULL,
  `created_at` int(10) unsigned NOT NULL,
  PRIMARY KEY (`id`),
  KEY `jobs_queue_index` (`queue`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `mail_outbox` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `recipient` varchar(254) NOT NULL,
  `dedupe_key` varchar(80) NOT NULL,
  `payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`payload`)),
  `attempts` smallint(5) unsigned NOT NULL DEFAULT 0,
  `next_attempt_at` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `claimed_at` timestamp NULL DEFAULT NULL,
  `sent_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `mail_outbox_dedupe_key_unique` (`dedupe_key`),
  KEY `mail_outbox_next_attempt_at_index` (`next_attempt_at`),
  KEY `mail_outbox_claimed_at_index` (`claimed_at`),
  KEY `mail_outbox_sent_at_index` (`sent_at`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `migrations` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `migration` varchar(255) NOT NULL,
  `batch` int(11) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `order_items` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint(20) unsigned NOT NULL,
  `variant_id` bigint(20) unsigned DEFAULT NULL,
  `product_name` varchar(255) NOT NULL,
  `sku` varchar(255) NOT NULL,
  `color` varchar(60) NOT NULL,
  `storage` varchar(16) NOT NULL,
  `quantity` int(11) NOT NULL,
  `unit_price` bigint(20) NOT NULL,
  `unit_cost` bigint(20) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `order_items_order_id_foreign` (`order_id`),
  KEY `order_items_variant_id_foreign` (`variant_id`),
  CONSTRAINT `order_items_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `order_items_variant_id_foreign` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `order_status_histories` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint(20) unsigned NOT NULL,
  `status` varchar(255) NOT NULL,
  `note` text DEFAULT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `order_status_histories_order_id_foreign` (`order_id`),
  KEY `order_status_histories_user_id_foreign` (`user_id`),
  CONSTRAINT `order_status_histories_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `order_status_histories_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `orders` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `number` varchar(255) NOT NULL,
  `idempotency_key` char(36) NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `recipient` varchar(255) NOT NULL,
  `phone` varchar(24) NOT NULL,
  `shipping_address` text NOT NULL,
  `subtotal` bigint(20) NOT NULL,
  `discount` bigint(20) NOT NULL DEFAULT 0,
  `shipping_fee` bigint(20) NOT NULL DEFAULT 0,
  `total` bigint(20) NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'pending',
  `payment_method` varchar(255) NOT NULL,
  `stock_released` tinyint(1) NOT NULL DEFAULT 0,
  `completed_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `orders_number_unique` (`number`),
  UNIQUE KEY `orders_idempotency_key_unique` (`idempotency_key`),
  KEY `orders_user_id_foreign` (`user_id`),
  KEY `orders_status_index` (`status`),
  CONSTRAINT `orders_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `password_resets` (
  `email` varchar(255) NOT NULL,
  `token` varchar(255) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  KEY `password_resets_email_index` (`email`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `payments` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint(20) unsigned NOT NULL,
  `method` varchar(255) NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'pending',
  `amount` bigint(20) NOT NULL,
  `reference` varchar(255) DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `payments_reference_unique` (`reference`),
  KEY `payments_order_id_foreign` (`order_id`),
  KEY `payments_expires_at_index` (`expires_at`),
  CONSTRAINT `payments_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `permissions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `label` varchar(255) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `permissions_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=33 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `personal_access_tokens` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `tokenable_type` varchar(255) NOT NULL,
  `tokenable_id` bigint(20) unsigned NOT NULL,
  `name` varchar(255) NOT NULL,
  `token` varchar(64) NOT NULL,
  `abilities` text DEFAULT NULL,
  `last_used_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `personal_access_tokens_token_unique` (`token`),
  KEY `personal_access_tokens_tokenable_type_tokenable_id_index` (`tokenable_type`,`tokenable_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `product_images` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `product_id` bigint(20) unsigned NOT NULL,
  `url` varchar(2048) NOT NULL,
  `position` smallint(5) unsigned NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `product_images_product_id_foreign` (`product_id`),
  CONSTRAINT `product_images_product_id_foreign` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `product_reviews` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `product_id` bigint(20) unsigned NOT NULL,
  `order_item_id` bigint(20) unsigned DEFAULT NULL,
  `rating` tinyint(3) unsigned NOT NULL,
  `body` text NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'pending',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `product_reviews_user_id_foreign` (`user_id`),
  KEY `product_reviews_product_id_foreign` (`product_id`),
  KEY `product_reviews_order_item_id_foreign` (`order_item_id`),
  CONSTRAINT `product_reviews_order_item_id_foreign` FOREIGN KEY (`order_item_id`) REFERENCES `order_items` (`id`) ON DELETE SET NULL,
  CONSTRAINT `product_reviews_product_id_foreign` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE,
  CONSTRAINT `product_reviews_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `product_variants` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `product_id` bigint(20) unsigned NOT NULL,
  `sku` varchar(255) NOT NULL,
  `color` varchar(60) NOT NULL,
  `storage` varchar(16) NOT NULL,
  `price` bigint(20) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `product_variants_product_id_color_storage_unique` (`product_id`,`color`,`storage`),
  UNIQUE KEY `product_variants_sku_unique` (`sku`),
  CONSTRAINT `product_variants_product_id_foreign` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=40 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `products` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `brand_id` bigint(20) unsigned NOT NULL,
  `category_id` bigint(20) unsigned DEFAULT NULL,
  `sku` varchar(255) NOT NULL,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `image_url` varchar(2048) DEFAULT NULL,
  `price` bigint(20) NOT NULL,
  `cost` bigint(20) NOT NULL DEFAULT 0,
  `ram` varchar(16) DEFAULT NULL,
  `storage` varchar(16) DEFAULT NULL,
  `screen` varchar(80) DEFAULT NULL,
  `cpu` varchar(120) DEFAULT NULL,
  `battery` varchar(80) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `products_sku_unique` (`sku`),
  UNIQUE KEY `products_slug_unique` (`slug`),
  KEY `products_category_id_foreign` (`category_id`),
  KEY `products_brand_id_is_active_index` (`brand_id`,`is_active`),
  CONSTRAINT `products_brand_id_foreign` FOREIGN KEY (`brand_id`) REFERENCES `brands` (`id`),
  CONSTRAINT `products_category_id_foreign` FOREIGN KEY (`category_id`) REFERENCES `categories` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=31 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `promotion_usages` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `promotion_id` bigint(20) unsigned NOT NULL,
  `order_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `promotion_usages_order_id_unique` (`order_id`),
  KEY `promotion_usages_promotion_id_foreign` (`promotion_id`),
  KEY `promotion_usages_user_id_foreign` (`user_id`),
  CONSTRAINT `promotion_usages_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `promotion_usages_promotion_id_foreign` FOREIGN KEY (`promotion_id`) REFERENCES `promotions` (`id`),
  CONSTRAINT `promotion_usages_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `promotions` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(255) NOT NULL,
  `percent_off` tinyint(3) unsigned NOT NULL,
  `min_subtotal` bigint(20) NOT NULL DEFAULT 0,
  `starts_at` timestamp NULL DEFAULT NULL,
  `ends_at` timestamp NULL DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `promotions_code_unique` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `purchase_order_items` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `purchase_order_id` bigint(20) unsigned NOT NULL,
  `variant_id` bigint(20) unsigned NOT NULL,
  `quantity` int(11) NOT NULL,
  `unit_cost` bigint(20) NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `purchase_order_items_purchase_order_id_foreign` (`purchase_order_id`),
  KEY `purchase_order_items_variant_id_foreign` (`variant_id`),
  CONSTRAINT `purchase_order_items_purchase_order_id_foreign` FOREIGN KEY (`purchase_order_id`) REFERENCES `purchase_orders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `purchase_order_items_variant_id_foreign` FOREIGN KEY (`variant_id`) REFERENCES `product_variants` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `purchase_orders` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `supplier_id` bigint(20) unsigned NOT NULL,
  `created_by` bigint(20) unsigned DEFAULT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'draft',
  `total` bigint(20) NOT NULL DEFAULT 0,
  `received_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `purchase_orders_supplier_id_foreign` (`supplier_id`),
  KEY `purchase_orders_created_by_foreign` (`created_by`),
  CONSTRAINT `purchase_orders_created_by_foreign` FOREIGN KEY (`created_by`) REFERENCES `users` (`id`) ON DELETE SET NULL,
  CONSTRAINT `purchase_orders_supplier_id_foreign` FOREIGN KEY (`supplier_id`) REFERENCES `suppliers` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `return_requests` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `order_id` bigint(20) unsigned NOT NULL,
  `user_id` bigint(20) unsigned NOT NULL,
  `reason` text NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'requested',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `return_requests_order_id_foreign` (`order_id`),
  KEY `return_requests_user_id_foreign` (`user_id`),
  CONSTRAINT `return_requests_order_id_foreign` FOREIGN KEY (`order_id`) REFERENCES `orders` (`id`) ON DELETE CASCADE,
  CONSTRAINT `return_requests_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `role_permissions` (
  `role_id` bigint(20) unsigned NOT NULL,
  `permission_id` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`role_id`,`permission_id`),
  KEY `role_permissions_permission_id_foreign` (`permission_id`),
  CONSTRAINT `role_permissions_permission_id_foreign` FOREIGN KEY (`permission_id`) REFERENCES `permissions` (`id`) ON DELETE CASCADE,
  CONSTRAINT `role_permissions_role_id_foreign` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `roles` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `label` varchar(255) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `roles_name_unique` (`name`)
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `sessions` (
  `id` varchar(255) NOT NULL,
  `user_id` bigint(20) unsigned DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` text DEFAULT NULL,
  `payload` longtext NOT NULL,
  `last_activity` int(11) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `sessions_user_id_index` (`user_id`),
  KEY `sessions_last_activity_index` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `settings` (
  `key` varchar(255) NOT NULL,
  `value` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `suppliers` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `phone` varchar(24) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `address` text DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `user_roles` (
  `user_id` bigint(20) unsigned NOT NULL,
  `role_id` bigint(20) unsigned NOT NULL,
  PRIMARY KEY (`user_id`,`role_id`),
  KEY `user_roles_role_id_foreign` (`role_id`),
  CONSTRAINT `user_roles_role_id_foreign` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`),
  CONSTRAINT `user_roles_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `users` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `email_verified_at` timestamp NULL DEFAULT NULL,
  `password` varchar(255) NOT NULL,
  `remember_token` varchar(100) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  `phone` varchar(24) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `deleted_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `users_email_unique` (`email`),
  UNIQUE KEY `users_phone_unique` (`phone`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `password_reset_otps` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `otp_hash` varchar(255) NOT NULL,
  `nonce` char(36) NOT NULL,
  `attempts` tinyint(3) unsigned NOT NULL DEFAULT 0,
  `expires_at` datetime NOT NULL,
  `last_sent_at` datetime NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `password_reset_otps_user_id_unique` (`user_id`),
  KEY `password_reset_otps_expires_at_index` (`expires_at`),
  CONSTRAINT `password_reset_otps_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `warranties` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `order_item_id` bigint(20) unsigned NOT NULL,
  `serial_number` varchar(255) DEFAULT NULL,
  `starts_on` date NOT NULL,
  `ends_on` date NOT NULL,
  `status` varchar(255) NOT NULL DEFAULT 'active',
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `warranties_order_item_id_unique` (`order_item_id`),
  UNIQUE KEY `warranties_serial_number_unique` (`serial_number`),
  CONSTRAINT `warranties_order_item_id_foreign` FOREIGN KEY (`order_item_id`) REFERENCES `order_items` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8 */;
CREATE TABLE `wishlists` (
  `id` bigint(20) unsigned NOT NULL AUTO_INCREMENT,
  `user_id` bigint(20) unsigned NOT NULL,
  `product_id` bigint(20) unsigned NOT NULL,
  `created_at` timestamp NULL DEFAULT NULL,
  `updated_at` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `wishlists_user_id_product_id_unique` (`user_id`,`product_id`),
  KEY `wishlists_product_id_foreign` (`product_id`),
  CONSTRAINT `wishlists_product_id_foreign` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE CASCADE,
  CONSTRAINT `wishlists_user_id_foreign` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `migrations` WRITE;
/*!40000 ALTER TABLE `migrations` DISABLE KEYS */;
INSERT INTO `migrations` VALUES (1,'2014_10_12_000000_create_users_table',1),(2,'2014_10_12_100000_create_password_resets_table',1),(3,'2019_08_19_000000_create_failed_jobs_table',1),(4,'2019_12_14_000001_create_personal_access_tokens_table',1),(5,'2026_12_18_000000_create_mobile_shop_tables',1),(6,'2026_12_18_000100_create_mail_outbox_table',2),(7,'2026_12_18_000200_create_framework_storage_tables',3),(8,'2026_12_18_000300_complete_payment_reset_flows',4);
/*!40000 ALTER TABLE `migrations` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `roles` WRITE;
/*!40000 ALTER TABLE `roles` DISABLE KEYS */;
INSERT INTO `roles` VALUES (1,'customer','Khách hàng',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(2,'administrator','Quản trị viên',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(3,'manager','Quản lý',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(4,'sales','Nhân viên bán hàng',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(5,'warehouse','Nhân viên kho',1,'2026-12-18 01:06:36','2026-12-18 01:06:36');
/*!40000 ALTER TABLE `roles` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `permissions` WRITE;
/*!40000 ALTER TABLE `permissions` DISABLE KEYS */;
INSERT INTO `permissions` VALUES (1,'dashboard.view','Xem tổng quan',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(2,'products.read','Xem sản phẩm',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(3,'products.create','Thêm sản phẩm',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(4,'products.update','Sửa sản phẩm',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(5,'products.delete','Ngừng kinh doanh sản phẩm',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(6,'categories.manage','Quản lý danh mục',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(7,'brands.manage','Quản lý thương hiệu',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(8,'suppliers.manage','Quản lý nhà cung cấp',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(9,'customers.read','Xem khách hàng',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(10,'customers.update','Sửa khách hàng',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(11,'promotions.manage','Quản lý khuyến mãi',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(12,'inventory.read','Xem tồn kho',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(13,'inventory.adjust','Điều chỉnh tồn kho',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(14,'imports.read','Xem phiếu nhập',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(15,'imports.create','Lập phiếu nhập',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(16,'imports.receive','Nhận hàng',1,'2026-12-18 01:06:36','2026-12-18 01:06:36'),(17,'imei.manage','Quản lý IMEI',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(18,'orders.read','Xem đơn hàng',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(19,'orders.update','Cập nhật đơn hàng',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(20,'orders.cancel','Hủy đơn hàng',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(21,'payments.read','Xem thanh toán',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(22,'payments.confirm','Xác nhận thanh toán',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(23,'payments.refund','Xác nhận hoàn tiền',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(24,'warranties.manage','Quản lý bảo hành',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(25,'returns.manage','Quản lý đổi trả',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(26,'reviews.moderate','Duyệt đánh giá',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(27,'users.read','Xem nhân viên',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(28,'users.manage','Quản lý nhân viên',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(29,'roles.manage','Quản lý vai trò',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(30,'reports.view','Xem báo cáo',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(31,'logs.read','Xem nhật ký',1,'2026-12-18 01:06:37','2026-12-18 01:06:37'),(32,'settings.manage','Quản lý cài đặt',1,'2026-12-18 01:06:37','2026-12-18 01:06:37');
/*!40000 ALTER TABLE `permissions` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `role_permissions` WRITE;
/*!40000 ALTER TABLE `role_permissions` DISABLE KEYS */;
INSERT INTO `role_permissions` VALUES (3,1),(3,2),(3,3),(3,4),(3,5),(3,6),(3,7),(3,8),(3,9),(3,10),(3,11),(3,12),(3,13),(3,14),(3,15),(3,16),(3,17),(3,18),(3,19),(3,20),(3,21),(3,22),(3,23),(3,24),(3,25),(3,26),(3,27),(3,30),(3,31),(4,1),(4,2),(4,9),(4,11),(4,18),(4,19),(4,21),(4,22),(4,24),(4,25),(4,26),(5,1),(5,2),(5,8),(5,12),(5,13),(5,14),(5,15),(5,16),(5,17),(5,18),(5,24),(5,25);
/*!40000 ALTER TABLE `role_permissions` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `categories` WRITE;
/*!40000 ALTER TABLE `categories` DISABLE KEYS */;
INSERT INTO `categories` VALUES (1,'Điện thoại','dien-thoai',NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09');
/*!40000 ALTER TABLE `categories` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `brands` WRITE;
/*!40000 ALTER TABLE `brands` DISABLE KEYS */;
INSERT INTO `brands` VALUES (1,'Apple','apple',1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(2,'Samsung','samsung',1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(3,'Xiaomi','xiaomi',1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(4,'OPPO','oppo',1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(5,'vivo','vivo',1,'2026-12-18 01:06:40','2026-12-18 01:06:40');
/*!40000 ALTER TABLE `brands` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `products` WRITE;
/*!40000 ALTER TABLE `products` DISABLE KEYS */;
INSERT INTO `products` VALUES (1,1,1,'PT-AP-17PM','iPhone 17 Pro Max','iphone-17-pro-max',NULL,NULL,33990000,0,'12GB','256GB','6.9 inch OLED 120Hz','Apple A19 Pro','4850 mAh',1,'2026-12-18 01:06:38','2026-12-18 01:06:38',NULL),(2,2,1,'PT-SS-S26U','Samsung Galaxy S26 Ultra','samsung-galaxy-s26-ultra',NULL,NULL,30990000,0,'12GB','256GB','6.8 inch Dynamic AMOLED','Snapdragon 8 Elite Gen 2','5000 mAh',1,'2026-12-18 01:06:39','2026-12-18 01:06:39',NULL),(3,3,1,'PT-XM-15U','Xiaomi 15 Ultra','xiaomi-15-ultra',NULL,'/images/PT-XM-15U.webp',25490000,0,'16GB','512GB','6.73 inch AMOLED 120Hz','Snapdragon 8 Elite','5400 mAh',1,'2026-12-18 01:06:40','2026-12-18 01:06:40',NULL),(4,4,1,'PT-OP-X8P','OPPO Find X8 Pro','oppo-find-x8-pro',NULL,'/images/PT-OP-X8P.webp',22990000,0,'16GB','512GB','6.78 inch LTPO OLED','Dimensity 9400','5910 mAh',1,'2026-12-18 01:06:40','2026-12-18 01:06:40',NULL),(5,5,1,'PT-VV-X200P','vivo X200 Pro','vivo-x200-pro',NULL,'/images/PT-VV-X200P.webp',23990000,0,'16GB','512GB','6.78 inch AMOLED','Dimensity 9400','6000 mAh',1,'2026-12-18 01:06:40','2026-12-18 01:06:40',NULL),(6,1,1,'PT-AP-17','iPhone 17','iphone-17',NULL,NULL,22490000,0,'8GB','128GB','6.3 inch OLED 120Hz','Apple A19','3800 mAh',1,'2026-12-18 01:06:40','2026-12-18 01:06:40',NULL),(19,1,1,'PTTKHT-IP15-128','iPhone 15','iphone-15-ip15-128',NULL,NULL,14990000,0,NULL,'128 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(20,1,1,'PTTKHT-IP16-128','iPhone 16','iphone-16-ip16-128',NULL,NULL,18990000,0,NULL,'128 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(21,1,1,'PTTKHT-IP16PM-256','iPhone 16 Pro Max','iphone-16-pro-max-ip16pm-256',NULL,NULL,27990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(22,2,1,'PTTKHT-SSA56-128','Samsung Galaxy A56 5G','samsung-galaxy-a56-5g-ssa56-128',NULL,NULL,8490000,0,NULL,'128 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(23,2,1,'PTTKHT-SSS25-256','Samsung Galaxy S25','samsung-galaxy-s25-sss25-256',NULL,NULL,17990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(24,2,1,'PTTKHT-SSS25U-256','Samsung Galaxy S25 Ultra','samsung-galaxy-s25-ultra-sss25u-256',NULL,NULL,25990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(25,3,1,'PTTKHT-XMRN14-128','Xiaomi Redmi Note 14','xiaomi-redmi-note-14-xmrn14-128',NULL,NULL,4490000,0,NULL,'128 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(26,3,1,'PTTKHT-XM14T-256','Xiaomi 14T','xiaomi-14t-xm14t-256',NULL,NULL,9990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(27,3,1,'PTTKHT-XM15-256','Xiaomi 15','xiaomi-15-xm15-256',NULL,NULL,17990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(28,4,1,'PTTKHT-OPRA5P-256','OPPO A5 Pro','oppo-a5-pro-opra5p-256',NULL,NULL,5990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(29,4,1,'PTTKHT-OPR13F-256','OPPO Reno13 F 5G','oppo-reno13-f-5g-opr13f-256',NULL,NULL,7990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL),(30,4,1,'PTTKHT-OPR13-256','OPPO Reno13 5G','oppo-reno13-5g-opr13-256',NULL,NULL,11990000,0,NULL,'256 GB',NULL,NULL,NULL,1,'2026-12-18 01:36:09','2026-12-18 01:36:09',NULL);
/*!40000 ALTER TABLE `products` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `product_variants` WRITE;
/*!40000 ALTER TABLE `product_variants` DISABLE KEYS */;
INSERT INTO `product_variants` VALUES (1,1,'PT-AP-17PM-TITAN-TU','Titan Tự Nhiên','256GB',33990000,1,'2026-12-18 01:06:38','2026-12-18 01:06:38'),(2,1,'PT-AP-17PM-TITAN-DE','Titan Đen','256GB',33990000,1,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(3,1,'PT-AP-17PM-TITAN-BA','Titan Bạc','256GB',33990000,1,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(4,2,'PT-SS-S26U-XAM-TITA','Xám Titanium','256GB',30990000,1,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(5,2,'PT-SS-S26U-DEN-TITA','Đen Titanium','256GB',30990000,1,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(6,2,'PT-SS-S26U-BAC-ANH-','Bạc Ánh Kim','256GB',30990000,1,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(7,3,'PT-XM-15U-DEN-CO-D','Đen Cổ Điển','512GB',25490000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(8,3,'PT-XM-15U-TRANG-SU','Trắng Sứ','512GB',25490000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(9,4,'PT-OP-X8P-TRANG-NG','Trắng Ngọc Trai','512GB',22990000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(10,4,'PT-OP-X8P-DEN-VU-T','Đen Vũ Trụ','512GB',22990000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(11,5,'PT-VV-X200P-XANH-TIT','Xanh Titanium','512GB',23990000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(12,5,'PT-VV-X200P-XAM-BAC','Xám Bạc','512GB',23990000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(13,6,'PT-AP-17-TRANG-BA','Trắng Bạc','128GB',22490000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(14,6,'PT-AP-17-DEN-GRAP','Đen Graphite','128GB',22490000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(15,6,'PT-AP-17-XANH-DUO','Xanh Dương Nhạt','128GB',22490000,1,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(28,19,'PTTKHT-IP15-128-DEFAULT','Đen','128 GB',14990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(29,20,'PTTKHT-IP16-128-DEFAULT','Trắng','128 GB',18990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(30,21,'PTTKHT-IP16PM-256-DEFAULT','Titan tự nhiên','256 GB',27990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(31,22,'PTTKHT-SSA56-128-DEFAULT','Xám','128 GB',8490000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(32,23,'PTTKHT-SSS25-256-DEFAULT','Xanh navy','256 GB',17990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(33,24,'PTTKHT-SSS25U-256-DEFAULT','Titan đen','256 GB',25990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(34,25,'PTTKHT-XMRN14-128-DEFAULT','Đen','128 GB',4490000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(35,26,'PTTKHT-XM14T-256-DEFAULT','Xám Titan','256 GB',9990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(36,27,'PTTKHT-XM15-256-DEFAULT','Đen','256 GB',17990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(37,28,'PTTKHT-OPRA5P-256-DEFAULT','Nâu','256 GB',5990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(38,29,'PTTKHT-OPR13F-256-DEFAULT','Xanh dương','256 GB',7990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09'),(39,30,'PTTKHT-OPR13-256-DEFAULT','Trắng','256 GB',11990000,1,'2026-12-18 01:36:09','2026-12-18 01:36:09');
/*!40000 ALTER TABLE `product_variants` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `inventories` WRITE;
/*!40000 ALTER TABLE `inventories` DISABLE KEYS */;
INSERT INTO `inventories` VALUES (1,1,24,0,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(2,2,0,0,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(3,3,0,0,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(4,4,18,0,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(5,5,0,0,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(6,6,0,0,'2026-12-18 01:06:39','2026-12-18 01:06:39'),(7,7,4,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(8,8,0,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(9,9,11,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(10,10,0,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(11,11,3,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(12,12,0,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(13,13,0,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(14,14,0,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(15,15,0,0,'2026-12-18 01:06:40','2026-12-18 01:06:40'),(28,28,9,0,'2026-12-18 08:34:40','2026-12-18 08:34:40'),(29,29,8,0,'2026-12-18 08:34:40','2026-12-18 08:34:40'),(30,30,5,0,'2026-12-18 08:34:40','2026-12-18 08:34:40'),(31,31,12,0,'2026-12-18 08:34:40','2026-12-18 08:34:40'),(32,32,6,0,'2026-12-18 08:34:40','2026-12-18 08:34:40'),(33,33,5,0,'2026-12-18 08:34:40','2026-12-18 08:34:40'),(34,34,16,0,'2026-12-18 08:34:41','2026-12-18 08:34:41'),(35,35,8,0,'2026-12-18 08:34:41','2026-12-18 08:34:41'),(36,36,6,0,'2026-12-18 08:34:41','2026-12-18 08:34:41'),(37,37,15,0,'2026-12-18 08:34:41','2026-12-18 08:34:41'),(38,38,9,0,'2026-12-18 08:34:41','2026-12-18 08:34:41'),(39,39,6,0,'2026-12-18 08:34:41','2026-12-18 08:34:41');
/*!40000 ALTER TABLE `inventories` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `promotions` WRITE;
/*!40000 ALTER TABLE `promotions` DISABLE KEYS */;
INSERT INTO `promotions` VALUES (1,'PHUCTHIEN27',10,0,NULL,NULL,1,'2026-12-18 01:06:40','2026-12-18 01:06:40');
/*!40000 ALTER TABLE `promotions` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;



-- Starting stock audit entries for PTTKHT reference products.
INSERT INTO inventory_transactions (variant_id,user_id,quantity_delta,balance_after,reason,reference,created_at,updated_at)
SELECT v.id,NULL,i.on_hand,i.on_hand-i.reserved,'opening','PTTKHT import',NOW(),NOW()
FROM product_variants v JOIN inventories i ON i.variant_id=v.id
WHERE v.sku LIKE 'PTTKHT-%' AND i.on_hand>0;
SET FOREIGN_KEY_CHECKS=1;

-- Demo staff accounts; shared password: PhucThien@2027
START TRANSACTION;
INSERT INTO users (name,email,password,is_active,created_at,updated_at) VALUES
('Quản trị viên','admin@example.test','$argon2id$v=19$m=19456,t=2,p=1$UUJ6LldCY1gzQ3FqcXd5dQ$Ez4uka9+6sVPpW4TvyavTO871xdgigqqQNqcMf/zueI',1,NOW(),NOW()),
('Quản lý cửa hàng','manager@example.test','$argon2id$v=19$m=19456,t=2,p=1$M05YdXZ6ZU5GRVlReU9YLg$voD9VauBPcRR78wbpMTbYeWpfcd3LiEKNHvJgIqGQuw',1,NOW(),NOW()),
('Nhân viên bán hàng','sales@example.test','$argon2id$v=19$m=19456,t=2,p=1$Yk01ejF5dDlXM3JGb0guWQ$Kz0m1EBT4XmZl7Zz6oGSbte0yu5GZVJ/7UP3wGOM+Oo',1,NOW(),NOW()),
('Nhân viên kho','warehouse@example.test','$argon2id$v=19$m=19456,t=2,p=1$ZmIuZ0FobHp0am1nLk1Uag$tiS1WrVH5a/lpwijADYHHbakYPfBgnIwoLQMIvcjCCo',1,NOW(),NOW())
ON DUPLICATE KEY UPDATE name=VALUES(name),password=VALUES(password),is_active=1,deleted_at=NULL,updated_at=NOW();
DELETE ur FROM user_roles ur JOIN users u ON u.id=ur.user_id WHERE u.email IN ('admin@example.test','manager@example.test','sales@example.test','warehouse@example.test');
INSERT IGNORE INTO user_roles (user_id,role_id) SELECT u.id,r.id FROM users u JOIN roles r ON
(u.email='admin@example.test' AND r.name='administrator') OR (u.email='manager@example.test' AND r.name='manager') OR (u.email='sales@example.test' AND r.name='sales') OR (u.email='warehouse@example.test' AND r.name='warehouse');
COMMIT;

-- Du lieu mau theo Phuc_Thien_Mobile_Khong_Footer.html
-- Chay trong phpMyAdmin sau khi chon database mobileshop.
-- Chi lam moi 5 don hang mau co ma DH-2027-100 den DH-2027-104.
START TRANSACTION;

INSERT INTO suppliers (name,phone,email,address,is_active,created_at,updated_at)
SELECT 'Nhà cung cấp mẫu 01','0900000001','supplier@example.test','Thành phố Hồ Chí Minh',1,NOW(),NOW()
WHERE NOT EXISTS (SELECT 1 FROM suppliers WHERE name='Nhà cung cấp mẫu 01');

INSERT INTO promotions (code,percent_off,min_subtotal,is_active,created_at,updated_at)
VALUES ('PHUCTHIEN27',10,0,1,NOW(),NOW())
ON DUPLICATE KEY UPDATE percent_off=VALUES(percent_off),min_subtotal=VALUES(min_subtotal),is_active=1,updated_at=NOW();

DELETE FROM order_status_histories WHERE order_id IN (SELECT id FROM orders WHERE number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104'));
DELETE w FROM warranties w JOIN order_items oi ON oi.id=w.order_item_id JOIN orders o ON o.id=oi.order_id WHERE o.number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104');
DELETE p FROM payments p JOIN orders o ON o.id=p.order_id WHERE o.number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104');
DELETE oi FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE o.number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104');

INSERT INTO orders (number,idempotency_key,user_id,recipient,phone,shipping_address,subtotal,discount,shipping_fee,total,status,payment_method,stock_released,completed_at,created_at,updated_at) VALUES
('DH-2027-104','d0202710-0104-4000-8000-000000000104',NULL,'Trần Minh Quân','0901234104','Quận 1, Thành phố Hồ Chí Minh',33990000,0,0,33990000,'pending','bank_transfer',0,NULL,'2026-12-18 09:00:00','2026-12-18 09:00:00'),
('DH-2027-103','d0202710-0103-4000-8000-000000000103',NULL,'Lê Thị Ngọc Hân','0901234103','Quận 3, Thành phố Hồ Chí Minh',30990000,0,0,30990000,'shipped','cod',0,NULL,'2026-12-17 09:00:00','2026-12-17 09:00:00'),
('DH-2027-102','d0202710-0102-4000-8000-000000000102',NULL,'Phạm Hoàng Nam','0901234102','Thành phố Thủ Đức',25490000,0,0,25490000,'completed','cod',0,'2026-12-16 16:00:00','2026-12-16 09:00:00','2026-12-16 16:00:00'),
('DH-2027-101','d0202710-0101-4000-8000-000000000101',NULL,'Võ Thị Thu Thảo','0901234101','Quận Bình Thạnh, Thành phố Hồ Chí Minh',22990000,0,0,22990000,'completed','bank_transfer',0,'2026-12-15 16:00:00','2026-12-15 09:00:00','2026-12-15 16:00:00'),
('DH-2027-100','d0202710-0100-4000-8000-000000000100',NULL,'Đặng Quốc Bảo','0901234100','Quận 7, Thành phố Hồ Chí Minh',22490000,0,0,22490000,'cancelled','cod',1,NULL,'2026-12-14 09:00:00','2026-12-14 10:00:00')
ON DUPLICATE KEY UPDATE idempotency_key=VALUES(idempotency_key),user_id=NULL,recipient=VALUES(recipient),phone=VALUES(phone),shipping_address=VALUES(shipping_address),subtotal=VALUES(subtotal),discount=VALUES(discount),shipping_fee=VALUES(shipping_fee),total=VALUES(total),status=VALUES(status),payment_method=VALUES(payment_method),stock_released=VALUES(stock_released),completed_at=VALUES(completed_at),created_at=VALUES(created_at),updated_at=VALUES(updated_at);

INSERT INTO order_items (order_id,variant_id,product_name,sku,color,storage,quantity,unit_price,unit_cost,created_at,updated_at)
SELECT o.id,v.id,p.name,v.sku,v.color,v.storage,1,v.price,p.cost,o.created_at,o.updated_at
FROM orders o JOIN product_variants v ON v.sku=CASE o.number WHEN 'DH-2027-104' THEN 'PT-AP-17PM-TITAN-TU' WHEN 'DH-2027-103' THEN 'PT-SS-S26U-XAM-TITA' WHEN 'DH-2027-102' THEN 'PT-XM-15U-DEN-CO-D' WHEN 'DH-2027-101' THEN 'PT-OP-X8P-TRANG-NG' WHEN 'DH-2027-100' THEN 'PT-AP-17-TRANG-BA' END
JOIN products p ON p.id=v.product_id
WHERE o.number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104');

INSERT INTO payments (order_id,method,status,amount,reference,created_at,updated_at)
SELECT id,payment_method,CASE status WHEN 'completed' THEN 'paid' WHEN 'cancelled' THEN 'voided' ELSE 'pending' END,total,NULL,created_at,updated_at
FROM orders WHERE number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104');

INSERT INTO order_status_histories (order_id,status,note,user_id,created_at,updated_at)
SELECT id,status,CASE status WHEN 'pending' THEN 'Đơn hàng mẫu chờ xác nhận' WHEN 'shipped' THEN 'Đơn hàng mẫu đang giao' WHEN 'completed' THEN 'Đơn hàng mẫu đã hoàn thành' ELSE 'Đơn hàng mẫu đã hủy' END,NULL,updated_at,updated_at
FROM orders WHERE number IN ('DH-2027-100','DH-2027-101','DH-2027-102','DH-2027-103','DH-2027-104');

INSERT INTO warranties (order_item_id,serial_number,starts_on,ends_on,status,created_at,updated_at)
SELECT oi.id,NULL,DATE(o.completed_at),DATE_ADD(DATE(o.completed_at),INTERVAL 12 MONTH),'active',o.completed_at,o.completed_at
FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE o.number IN ('DH-2027-101','DH-2027-102') AND o.status='completed';

COMMIT;

-- Demo records for customer, returns, reviews, IMEI, and store settings.
-- The historical order is older than 30 days, so it does not affect the dashboard snapshot.
START TRANSACTION;

INSERT INTO users (name,email,password,phone,is_active,created_at,updated_at)
VALUES ('Khách hàng mẫu','customer@example.test','$argon2id$v=19$m=19456,t=2,p=1$UUJ6LldCY1gzQ3FqcXd5dQ$Ez4uka9+6sVPpW4TvyavTO871xdgigqqQNqcMf/zueI','0901234000',1,NOW(),NOW())
ON DUPLICATE KEY UPDATE name=VALUES(name),password=VALUES(password),is_active=1,deleted_at=NULL,updated_at=NOW();

INSERT IGNORE INTO customers (user_id,created_at,updated_at)
SELECT id,NOW(),NOW() FROM users WHERE email='customer@example.test';
INSERT IGNORE INTO user_roles (user_id,role_id)
SELECT u.id,r.id FROM users u JOIN roles r ON r.name='customer' WHERE u.email='customer@example.test';

DELETE FROM return_requests WHERE order_id IN (SELECT id FROM orders WHERE number='DH-2027-099');
DELETE FROM product_reviews WHERE order_item_id IN (SELECT oi.id FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE o.number='DH-2027-099');
DELETE FROM warranties WHERE order_item_id IN (SELECT oi.id FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE o.number='DH-2027-099');
DELETE FROM order_status_histories WHERE order_id IN (SELECT id FROM orders WHERE number='DH-2027-099');
DELETE FROM payments WHERE order_id IN (SELECT id FROM orders WHERE number='DH-2027-099');
DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE number='DH-2027-099');

INSERT INTO orders (number,idempotency_key,user_id,recipient,phone,shipping_address,subtotal,discount,shipping_fee,total,status,payment_method,stock_released,completed_at,created_at,updated_at)
SELECT 'DH-2027-099','d0202710-0099-4000-8000-000000000099',u.id,u.name,u.phone,'Quận 1, Thành phố Hồ Chí Minh',14990000,0,0,14990000,'completed','cod',0,'2026-11-04 15:00:00','2026-11-04 09:00:00','2026-11-04 15:00:00'
FROM users u WHERE u.email='customer@example.test'
ON DUPLICATE KEY UPDATE user_id=VALUES(user_id),recipient=VALUES(recipient),phone=VALUES(phone),shipping_address=VALUES(shipping_address),subtotal=VALUES(subtotal),total=VALUES(total),status='completed',payment_method='cod',stock_released=0,completed_at=VALUES(completed_at),created_at=VALUES(created_at),updated_at=VALUES(updated_at);

INSERT INTO order_items (order_id,variant_id,product_name,sku,color,storage,quantity,unit_price,unit_cost,created_at,updated_at)
SELECT o.id,v.id,p.name,v.sku,v.color,v.storage,1,v.price,p.cost,o.created_at,o.updated_at
FROM orders o JOIN product_variants v ON v.sku='PTTKHT-IP15-128-DEFAULT' JOIN products p ON p.id=v.product_id
WHERE o.number='DH-2027-099';

UPDATE inventories i JOIN product_variants v ON v.id=i.variant_id SET i.on_hand=8,i.updated_at=NOW() WHERE v.sku='PTTKHT-IP15-128-DEFAULT';
INSERT INTO inventory_transactions (variant_id,user_id,quantity_delta,balance_after,reason,reference,created_at,updated_at)
SELECT v.id,NULL,-1,8,'sample_order','DH-2027-099','2026-11-04 09:00:00','2026-11-04 09:00:00'
FROM product_variants v WHERE v.sku='PTTKHT-IP15-128-DEFAULT'
AND NOT EXISTS (SELECT 1 FROM inventory_transactions WHERE reference='DH-2027-099' AND reason='sample_order');

INSERT INTO payments (order_id,method,status,amount,reference,created_at,updated_at)
SELECT id,'cod','paid',total,NULL,created_at,updated_at FROM orders WHERE number='DH-2027-099';
INSERT INTO order_status_histories (order_id,status,note,user_id,created_at,updated_at)
SELECT id,'completed','Đơn mẫu lịch sử đã hoàn thành',NULL,updated_at,updated_at FROM orders WHERE number='DH-2027-099';

INSERT INTO return_requests (order_id,user_id,reason,status,created_at,updated_at)
SELECT o.id,u.id,'Hộp sản phẩm bị móp trong quá trình vận chuyển.','approved','2026-11-07 10:00:00','2026-11-08 10:00:00'
FROM orders o JOIN users u ON u.email='customer@example.test' WHERE o.number='DH-2027-099';
INSERT INTO product_reviews (user_id,product_id,order_item_id,rating,body,status,created_at,updated_at)
SELECT u.id,p.id,oi.id,5,'Sản phẩm đúng mô tả, đóng gói chắc chắn.','pending','2026-11-09 10:00:00','2026-11-09 10:00:00'
FROM users u JOIN orders o ON o.user_id=u.id JOIN order_items oi ON oi.order_id=o.id JOIN product_variants v ON v.id=oi.variant_id JOIN products p ON p.id=v.product_id
WHERE u.email='customer@example.test' AND o.number='DH-2027-099';
INSERT INTO warranties (order_item_id,serial_number,starts_on,ends_on,status,created_at,updated_at)
SELECT oi.id,'DEMO-WARRANTY-099','2026-11-04','2027-11-04','active','2026-11-04 15:00:00','2026-11-04 15:00:00'
FROM order_items oi JOIN orders o ON o.id=oi.order_id WHERE o.number='DH-2027-099';

INSERT INTO imeis (variant_id,imei,status,created_at,updated_at)
SELECT v.id,s.imei,'in_stock',NOW(),NOW()
FROM (SELECT 'PT-AP-17PM-TITAN-TU' sku,'356938035643809' imei UNION ALL SELECT 'PT-SS-S26U-XAM-TITA','356938035643817' UNION ALL SELECT 'PT-XM-15U-DEN-CO-D','356938035643825') s
JOIN product_variants v ON v.sku=s.sku
WHERE NOT EXISTS (SELECT 1 FROM imeis i WHERE i.imei=s.imei);

INSERT INTO settings (`key`,`value`,created_at,updated_at) VALUES
('store_name','MOBILE SHOP',NOW(),NOW()),
('store_phone','1900 6868',NOW(),NOW()),
('store_email','cskh@phucthienmobile.vn',NOW(),NOW()),
('low_stock_threshold','5',NOW(),NOW()),
('default_shipping_fee','0',NOW(),NOW())
ON DUPLICATE KEY UPDATE `value`=VALUES(`value`),updated_at=NOW();

COMMIT;
