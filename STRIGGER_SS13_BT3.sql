-- Phân tích & Giải pháp
-- Cấu trúc bảng log Price_Changes_Log:
-- log_id (PK, AUTO_INCREMENT)
-- medicine_id (FK tham chiếu bảng Medicines)
-- old_price (giá cũ)
-- new_price (giá mới)
-- change_type (TĂNG GIÁ hoặc GIẢM GIÁ)
-- difference (số tiền chênh lệch)
-- change_time (thời điểm cập nhật)
-- Thời điểm kích hoạt Trigger:  
-- AFTER UPDATE trên bảng Medicines.
-- Luồng logic xử lý (OLD/NEW):
-- Nếu NEW.price <= 0 → chặn ngay bằng SIGNAL.

-- Nếu NEW.price = OLD.price → không làm gì (không sinh log).
-- Nếu NEW.price > OLD.price → ghi log với trạng thái 'TĂNG GIÁ' và chênh lệch = NEW.price - OLD.price.
-- Nếu NEW.price < OLD.price → ghi log với trạng thái 'GIẢM GIÁ' và chênh lệch = OLD.price - NEW.price.
-- Triển khai
-- Tạo bảng log:
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(10,2) NOT NULL,
    new_price DECIMAL(10,2) NOT NULL,
    change_type VARCHAR(20) NOT NULL,
    difference DECIMAL(10,2) NOT NULL,
    change_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);
-- Tạo Trigger:
DELIMITER //
CREATE TRIGGER TrackPriceChanges
AFTER UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- Chặn giá mới <= 0
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ!';
    END IF;

    -- Nếu giá không đổi thì bỏ qua
    IF NEW.price <> OLD.price THEN
        IF NEW.price > OLD.price THEN
            INSERT INTO Price_Changes_Log(medicine_id, old_price, new_price, change_type, difference)
            VALUES (NEW.medicine_id, OLD.price, NEW.price, 'TĂNG GIÁ', NEW.price - OLD.price);
        ELSE
            INSERT INTO Price_Changes_Log(medicine_id, old_price, new_price, change_type, difference)
            VALUES (NEW.medicine_id, OLD.price, NEW.price, 'GIẢM GIÁ', OLD.price - NEW.price);
        END IF;
    END IF;
END //
DELIMITER ;
-- Kiểm thử
-- Tăng giá hợp lệ:
UPDATE Medicines SET price = 150000 WHERE medicine_id = 1;
-- Log ghi 'TĂNG GIÁ'.

-- Giảm giá hợp lệ:
UPDATE Medicines SET price = 90000 WHERE medicine_id = 1;
-- Log ghi 'GIẢM GIÁ'.

-- Cập nhật thông tin khác (giá không đổi):
UPDATE Medicines SET stock = 200 WHERE medicine_id = 1;
-- Không sinh log.
-- Giá mới âm hoặc bằng 0:
UPDATE Medicines SET price = -5000 WHERE medicine_id = 1;
-- Bị chặn, báo lỗi: “Lỗi: Giá thuốc mới không hợp lệ!”.