USE Highland_coffee;
DELIMITER $$
DROP PROCEDURE IF EXISTS SP_AppChuyenTrangThai$$
CREATE PROCEDURE SP_AppChuyenTrangThai(IN p_id INT, IN p_status VARCHAR(30), IN p_payment INT)
BEGIN
 IF NOT EXISTS(SELECT 1 FROM HOA_DON WHERE Ma_HD=p_id) THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Hoa don khong ton tai';
 END IF;
 IF p_status NOT IN ('CHO_POS_XAC_NHAN','DANG_CHUAN_BI','HOAN_TAT','DA_HUY') OR p_status IS NULL THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Trang thai khong hop le';
 END IF;
 UPDATE HOA_DON SET Ma_PT=COALESCE(p_payment,Ma_PT),Trang_thai=p_status WHERE Ma_HD=p_id;
END$$
DELIMITER ;

-- Fix cursor local variable shadowing the Trang_thai column.
DELIMITER $$
DROP FUNCTION IF EXISTS FN_DemVoucherKhaDung$$
CREATE FUNCTION FN_DemVoucherKhaDung(f_ma_kh INT) RETURNS INT 
READS SQL DATA
BEGIN
	DECLARE dem 		INT DEFAULT 0;
    DECLARE flag 		INT DEFAULT 0;
    DECLARE han_sd 		DATETIME;
    DECLARE v_trang_thai VARCHAR(30);
    
    DECLARE cur_vccn CURSOR FOR
		SELECT 	HSD, Trang_thai
		FROM 	VOUCHER_CA_NHAN 
		WHERE 	Ma_KH = f_ma_kh;
	
    DECLARE CONTINUE HANDLER FOR NOT FOUND 
		SET flag = 1;
        
	IF f_ma_kh IS NULL THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thieu thong tin Ma Khach hang';
	END IF;
    IF NOT EXISTS (SELECT 1 FROM KHACH_HANG WHERE Ma_KH = f_ma_kh) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khach hang khong ton tai';
	END IF;
    
    OPEN cur_vccn;
    Vong_lap: LOOP
		FETCH cur_vccn INTO han_sd, v_trang_thai;
        IF flag = 1 THEN
			LEAVE Vong_lap;
		END IF;
        
        IF han_sd >= NOW() AND v_trang_thai = 'CHUA_SU_DUNG' THEN
			SET dem = dem + 1;
		END IF;
	END LOOP;
    
    CLOSE cur_vccn;
    
    RETURN dem;
END$$
DROP FUNCTION IF EXISTS FN_TongChiTieuKhachHang$$
CREATE FUNCTION FN_TongChiTieuKhachHang(f_ma_kh INT) RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN 
	DECLARE tongchitieu DECIMAL(12,2) DEFAULT 0;
    DECLARE tongtien DECIMAL(12, 2);
    DECLARE tiengiam DECIMAL(12, 2);
    DECLARE flag INT DEFAULT 0;
    DECLARE v_trang_thai VARCHAR(30);
    
    DECLARE cur_hd CURSOR FOR
		SELECT Tong_tien, So_tien_giam, Trang_thai 
        FROM HOA_DON WHERE Ma_KH = f_ma_kh;
	
    DECLARE CONTINUE HANDLER FOR NOT FOUND
		SET flag = 1;
        
	IF f_ma_kh IS NULL THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thieu thong tin Ma Khach hang';
	END IF;
    IF NOT EXISTS (SELECT 1 FROM KHACH_HANG WHERE Ma_KH = f_ma_kh) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khach hang khong ton tai';
	END IF;
        
	OPEN cur_hd;
    
    Vong_lap: LOOP
		FETCH cur_hd INTO tongtien, tiengiam, v_trang_thai;
        IF flag = 1 THEN
			LEAVE Vong_lap;
		END IF;
        
        IF v_trang_thai = 'HOAN_TAT' THEN
			SET tongchitieu = tongchitieu + tongtien - tiengiam;
		END IF;
	END LOOP;
    
	CLOSE cur_hd;
	
    RETURN tongchitieu;
END$$
DELIMITER ;
