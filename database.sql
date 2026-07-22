-- =====================================================================
-- Canteen Pre-Order System - Database Schema
-- Import this file via phpMyAdmin (or `mysql -u root -p < database.sql`)
-- =====================================================================

CREATE DATABASE IF NOT EXISTS `canteen_preorder` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `canteen_preorder`;

-- ---------------------------------------------------------------------
-- Table: users
-- Core account table for Admin, Student and Faculty
-- ---------------------------------------------------------------------
CREATE TABLE `users` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `role` ENUM('admin','student','faculty') NOT NULL DEFAULT 'student',
  `full_name` VARCHAR(100) NOT NULL,
  `email` VARCHAR(150) NOT NULL UNIQUE,
  `phone` VARCHAR(20) DEFAULT NULL,
  `password` VARCHAR(255) NOT NULL,
  `balance` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `status` ENUM('active','disabled') NOT NULL DEFAULT 'active',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: student_details
-- Extra fields collected only when role = student
-- ---------------------------------------------------------------------
CREATE TABLE `student_details` (
  `user_id` INT PRIMARY KEY,
  `student_id` VARCHAR(50) NOT NULL UNIQUE,
  `batch` VARCHAR(50) NOT NULL,
  `department` VARCHAR(100) NOT NULL,
  `semester` VARCHAR(20) DEFAULT NULL,
  FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: faculty_details
-- Extra fields collected only when role = faculty
-- ---------------------------------------------------------------------
CREATE TABLE `faculty_details` (
  `user_id` INT PRIMARY KEY,
  `employee_id` VARCHAR(50) NOT NULL UNIQUE,
  `subject` VARCHAR(100) NOT NULL,
  `department` VARCHAR(100) NOT NULL,
  `designation` VARCHAR(100) DEFAULT NULL,
  FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: meal_schedules
-- Admin-defined timing schedules e.g. Breakfast / Lunch / Dinner
-- ---------------------------------------------------------------------
CREATE TABLE `meal_schedules` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `meal_name` VARCHAR(50) NOT NULL,
  `start_time` TIME NOT NULL,
  `end_time` TIME NOT NULL,
  `order_close_time` TIME NOT NULL,
  `is_active` TINYINT(1) NOT NULL DEFAULT 1,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: menu_categories (simple free-text category on menu_items is used
-- instead of a separate table to keep things simple for phpMyAdmin setup)
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- Table: menu_items
-- ---------------------------------------------------------------------
CREATE TABLE `menu_items` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `name` VARCHAR(150) NOT NULL,
  `description` VARCHAR(255) DEFAULT NULL,
  `category` VARCHAR(50) DEFAULT 'General',
  `price` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `image` VARCHAR(255) DEFAULT NULL,
  `stock` INT NOT NULL DEFAULT 0,
  `availability` ENUM('available','unavailable') NOT NULL DEFAULT 'available',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: cart
-- Holds active (not yet finalized) reservations per user per schedule
-- ---------------------------------------------------------------------
CREATE TABLE `cart` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT NOT NULL,
  `menu_item_id` INT NOT NULL,
  `schedule_id` INT NOT NULL,
  `quantity` INT NOT NULL DEFAULT 1,
  `order_date` DATE NOT NULL,
  `added_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`menu_item_id`) REFERENCES `menu_items`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`schedule_id`) REFERENCES `meal_schedules`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: orders
-- One row per user per finalized schedule/date
-- ---------------------------------------------------------------------
CREATE TABLE `orders` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT NOT NULL,
  `schedule_id` INT NOT NULL,
  `order_date` DATE NOT NULL,
  `total_amount` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  `status` ENUM('finalized','preparing','ready','completed','cancelled') NOT NULL DEFAULT 'finalized',
  `cancel_reason` VARCHAR(255) DEFAULT NULL,
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`schedule_id`) REFERENCES `meal_schedules`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: order_items
-- ---------------------------------------------------------------------
CREATE TABLE `order_items` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `order_id` INT NOT NULL,
  `menu_item_id` INT NOT NULL,
  `item_name` VARCHAR(150) NOT NULL,
  `quantity` INT NOT NULL DEFAULT 1,
  `price_each` DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  FOREIGN KEY (`order_id`) REFERENCES `orders`(`id`) ON DELETE CASCADE,
  FOREIGN KEY (`menu_item_id`) REFERENCES `menu_items`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: transactions
-- Full ledger of balance recharges and deductions
-- ---------------------------------------------------------------------
CREATE TABLE `transactions` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `user_id` INT NOT NULL,
  `amount` DECIMAL(10,2) NOT NULL,
  `type` ENUM('recharge','deduction','refund') NOT NULL,
  `description` VARCHAR(255) DEFAULT NULL,
  `created_by` INT DEFAULT NULL COMMENT 'admin user id if recharge was done by admin',
  `created_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (`user_id`) REFERENCES `users`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Table: processed_schedules
-- Prevents a schedule from being finalized twice on the same day
-- ---------------------------------------------------------------------
CREATE TABLE `processed_schedules` (
  `id` INT AUTO_INCREMENT PRIMARY KEY,
  `schedule_id` INT NOT NULL,
  `process_date` DATE NOT NULL,
  `processed_at` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY `uniq_schedule_date` (`schedule_id`,`process_date`),
  FOREIGN KEY (`schedule_id`) REFERENCES `meal_schedules`(`id`) ON DELETE CASCADE
) ENGINE=InnoDB;

-- =====================================================================
-- Seed data
-- =====================================================================

-- NOTE: No admin account is seeded here because password hashes must be
-- generated by PHP at runtime (bcrypt salts are random). After importing
-- this file, open /auth/setup_admin.php in your browser ONCE to create
-- the first admin account (default: admin@canteen.com / admin123), then
-- delete that file for security.

-- A couple of sample meal schedules
INSERT INTO `meal_schedules` (`meal_name`,`start_time`,`end_time`,`order_close_time`,`is_active`) VALUES
('Breakfast','07:00:00','09:00:00','08:45:00',1),
('Lunch','11:00:00','13:30:00','11:00:00',1),
('Dinner','18:00:00','20:00:00','17:45:00',1);

-- Sample menu items
INSERT INTO `menu_items` (`name`,`description`,`category`,`price`,`image`,`stock`,`availability`) VALUES
('Veg Fried Rice','Steamed rice tossed with fresh vegetables','Lunch',120.00,NULL,30,'available'),
('Chicken Momo','Steamed dumplings served with spicy chutney','Snacks',150.00,NULL,25,'available'),
('Masala Tea','Hot spiced milk tea','Beverages',30.00,NULL,50,'available'),
('Egg Sandwich','Grilled sandwich with egg, cheese and veggies','Breakfast',90.00,NULL,20,'available'),
('Buff Chowmein','Stir fried noodles with buff and vegetables','Lunch',140.00,NULL,20,'available');
