SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS Highland_coffee CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE Highland_coffee;



-- =============================
-- 1.1. TABLE + CONSTRAINT
-- =============================

-- 1. Bảng DANH_MUC
CREATE TABLE DANH_MUC (
	Ma_danh_muc 	INT AUTO_INCREMENT PRIMARY KEY, 
    Ten_danh_muc	VARCHAR(50) NOT NULL UNIQUE,
	Mo_ta			VARCHAR(200) NULL
);

-- 2. Bảng KICH_THUOC
CREATE TABLE KICH_THUOC (
    Ma_size 				INT AUTO_INCREMENT PRIMARY KEY,
    Ten_size 				VARCHAR(20) NOT NULL UNIQUE,
    
    CONSTRAINT CHK_KichThuoc_MaSize CHECK (Ten_size IN ('XS', 'S', 'M', 'L', 'XL'))
);

-- 3. Bảng SAN_PHAM (Thực thể cha - Superclass)
CREATE TABLE SAN_PHAM (
    Ma_SP 					INT AUTO_INCREMENT PRIMARY KEY,
    Ten_SP 					VARCHAR(100) NOT NULL,
    Loai_SP 				VARCHAR(20) NOT NULL,
    Mo_ta 					VARCHAR(200) NULL,
    Trang_thai 				VARCHAR(50) NOT NULL DEFAULT 'Đang bán',
    
    CONSTRAINT CHK_SP_Ten CHECK (CHAR_LENGTH(LTRIM(RTRIM(Ten_SP))) >= 3),
    CONSTRAINT CHK_SP_LoaiSP CHECK (Loai_SP IN ('MON_NUOC', 'BANH_NGOT')),
    CONSTRAINT CHK_SP_TrangThai CHECK (Trang_thai IN ('Đang bán', 'Hết hàng', 'Ngừng kinh doanh'))
);

-- 4. Bảng SAN_PHAM_THUOC_DANH_MUC (Liên kết M:N)
CREATE TABLE SAN_PHAM_THUOC_DANH_MUC (
    Ma_SP 			INT NOT NULL,
    Ma_danh_muc 	INT NOT NULL,
    PRIMARY KEY (Ma_SP, Ma_danh_muc),
    
    CONSTRAINT FK_SPTDM_SanPham FOREIGN KEY (Ma_SP) REFERENCES SAN_PHAM(Ma_SP) ON DELETE CASCADE,
    CONSTRAINT FK_SPTDM_DanhMuc FOREIGN KEY (Ma_danh_muc) REFERENCES DANH_MUC(Ma_danh_muc) ON DELETE CASCADE
);

-- 5. Bảng BANH_NGOT (Thực thể con - Subclass)
CREATE TABLE BANH_NGOT(
	Ma_SP 		INT PRIMARY KEY,
    Don_gia		Decimal(12, 2) NOT NULL,
    
    CONSTRAINT FK_BN_Ma_SP FOREIGN KEY (Ma_SP) REFERENCES SAN_PHAM(Ma_SP) ON DELETE CASCADE,
    CONSTRAINT CHK_BN_Dongia CHECK (Don_gia >= 5000)
);

-- 6. Bảng MON_NUOC (Thực thể con - Subclass)
CREATE TABLE MON_NUOC (
    Ma_SP 		INT PRIMARY KEY,
    
    CONSTRAINT FK_MON_NUOC_Ma_SP FOREIGN KEY (Ma_SP) REFERENCES SAN_PHAM(Ma_SP) ON DELETE CASCADE
);

-- 7. Bảng GIA_SIZE (Giá bán theo kích thước của MON_NUOC)
CREATE TABLE GIA_SIZE (
    Ma_SP 		INT NOT NULL,
    Ma_size 	INT NOT NULL,
    Gia_ban 	DECIMAL(12, 2) NOT NULL,
    PRIMARY KEY (Ma_SP, Ma_size),
    
    CONSTRAINT FK_ChonSize_MonNuoc 		FOREIGN KEY (Ma_SP) REFERENCES MON_NUOC(Ma_SP) ON DELETE CASCADE,
    CONSTRAINT FK_ChonSize_KichThuoc 	FOREIGN KEY (Ma_size) REFERENCES KICH_THUOC(Ma_size) ON DELETE CASCADE,
    CONSTRAINT CHK_ChonSize_GiaBan 		CHECK (Gia_ban >= 5000)
);

-- 8. Bảng TOPPING
CREATE TABLE TOPPING (
    Ma_topping 		INT AUTO_INCREMENT PRIMARY KEY,
    Ten_topping 	VARCHAR(50) NOT NULL UNIQUE,
    Don_gia 		DECIMAL(12, 2) NOT NULL,
    
    CONSTRAINT CHK_Topping_DonGia CHECK (Don_gia > 0)
);

-- 9. Bảng CHI_NHANH
CREATE TABLE CHI_NHANH (
    Ma_CN 		INT AUTO_INCREMENT PRIMARY KEY,
    Ten_CN 		VARCHAR(100) NOT NULL,
    Dia_chi 	VARCHAR(200) NOT NULL,
    Trang_thai 	VARCHAR(50) NOT NULL DEFAULT 'Mở cửa',
    
    CONSTRAINT CHK_ChiNhanh_TrangThai CHECK (Trang_thai IN ('Mở cửa', 'Đóng cửa', 'Bảo trì'))
);

-- 10. Bảng SDT_CN (Thuộc tính đa trị SDT của Chi nhánh)
CREATE TABLE SDT_CN (
    Ma_CN 		INT NOT NULL,
    SDT 		VARCHAR(15) NOT NULL,
    PRIMARY KEY (Ma_CN, SDT),
    
    CONSTRAINT FK_SDTCN_ChiNhanh FOREIGN KEY (Ma_CN) REFERENCES CHI_NHANH(Ma_CN) ON DELETE CASCADE,
    CONSTRAINT CHK_SDTCN_Format CHECK (REGEXP_LIKE(SDT, '^[0-9]{10,11}$', 'c'))
);

-- 11. Bảng PTTT (Phương thức thanh toán)
CREATE TABLE PTTT(
	Ma_PT 		INT PRIMARY KEY,
    Ten_PT		VARCHAR(100) NOT NULL 
);

-- 12. Bảng KHACH_HANG (Ràng buộc 1.3.b: SDT, Email là UNIQUE; không lưu mật khẩu)
CREATE TABLE KHACH_HANG (
    Ma_KH 			INT PRIMARY KEY,
    Ho 				VARCHAR(20) NOT NULL,
    Ten 			VARCHAR(30) NOT NULL,
    SDT 			VARCHAR(15) NOT NULL UNIQUE,
    Email 			VARCHAR(50) NOT NULL UNIQUE,
    Ngay_tao 		DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Diem_tich_luy 	INT NOT NULL DEFAULT 0, -- Thuộc tính dẫn xuất
    Hang_thanh_vien VARCHAR(20) NOT NULL DEFAULT 'MEMBER',
    
    CONSTRAINT CHK_KhachHang_SDT 	CHECK (REGEXP_LIKE(SDT, '^0[0-9]{9}$')),
    CONSTRAINT CHK_KhachHang_Diem 	CHECK (Diem_tich_luy >= 0),
    CONSTRAINT CHK_KhachHang_Hang 	CHECK (Hang_thanh_vien IN ('MEMBER', 'SILVER', 'GOLD', 'DIAMOND'))
);

-- 13. Bảng VOUCHER
CREATE TABLE VOUCHER (
    Ma_Voucher 		INT AUTO_INCREMENT PRIMARY KEY,
    Ten_Voucher 	VARCHAR(100) NOT NULL,
    Diem_doi 		INT NOT NULL,
    Phan_tram_giam 	DECIMAL(5, 2) NOT NULL,
    Giam_toi_da 	DECIMAL(12, 2) NOT NULL,
    Dieu_kien 		DECIMAL(12, 2) NOT NULL DEFAULT 0,
    Tgian_hieu_luc INT NOT NULL,
    
    CONSTRAINT CHK_Voucher_DiemDoi 		CHECK (Diem_doi > 0),
    CONSTRAINT CHK_Voucher_PhanTram 	CHECK (Phan_tram_giam > 0 AND Phan_tram_giam <= 100),
    CONSTRAINT CHK_Voucher_GiamToiDa 	CHECK (Giam_toi_da > 0),
    CONSTRAINT CHK_Voucher_DieuKien 	CHECK (Dieu_kien >= 0),
    CONSTRAINT CHK_Voucher_HieuLuc 		CHECK (Tgian_hieu_luc > 0)
);

-- 14. Bảng VOUCHER_CA_NHAN
CREATE TABLE VOUCHER_CA_NHAN (
    Ma_VCCN 	INT AUTO_INCREMENT PRIMARY KEY,
    Ngay_doi 	DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    HSD 		DATETIME NOT NULL,										-- Derived attribute
    Trang_thai 	VARCHAR(30) NOT NULL DEFAULT 'CHUA_SU_DUNG',
    Ma_Voucher 	INT NOT NULL,
    Ma_KH 		INT NOT NULL,
    
    CONSTRAINT UQ_VCCN_KhachHang UNIQUE (Ma_VCCN, Ma_KH), -- Phục vụ khoá ngoại tham chiếu tới
    CONSTRAINT FK_VCCN_Voucher FOREIGN KEY (Ma_Voucher) REFERENCES VOUCHER(Ma_Voucher),
    CONSTRAINT FK_VCCN_KhachHang FOREIGN KEY (Ma_KH) REFERENCES KHACH_HANG(Ma_KH),
    CONSTRAINT CHK_VCCN_HSD CHECK (HSD > Ngay_doi),
    CONSTRAINT CHK_VCCN_TrangThai CHECK (Trang_thai IN ('CHUA_SU_DUNG', 'DA_SU_DUNG', 'HET_HAN'))
);

-- 15. Bảng HOA_DON 
CREATE TABLE HOA_DON(
    Ma_HD 			INT AUTO_INCREMENT PRIMARY KEY,
    Ngay_tao 		DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Tong_tien 		DECIMAL(12, 2) NOT NULL DEFAULT 0,      -- Thuộc tính dẫn xuất
    So_tien_giam 	DECIMAL(12, 2) NOT NULL DEFAULT 0,	  -- Thuộc tính dẫn xuất
    Trang_thai 		VARCHAR(30) NOT NULL DEFAULT 'GIO_HANG',
    Ma_CN 			INT NOT NULL,
    Ma_PT 			INT NULL,
    Ma_KH 			INT NOT NULL,
    Ma_VCCN 		INT NULL,
    Diem_tich_luy_nhan INT NOT NULL DEFAULT 0,        -- Thuộc tính dẫn xuất
    
    CONSTRAINT UQ_HoaDon_KhachHang UNIQUE (Ma_HD, Ma_KH), -- Phục vụ khoá ngoại tham chiếu tới
    CONSTRAINT UQ_HoaDon_MaVCCN_NotNull UNIQUE (Ma_VCCN),
    CONSTRAINT FK_HoaDon_ChiNhanh 		FOREIGN KEY (Ma_CN) REFERENCES CHI_NHANH(Ma_CN),
    CONSTRAINT FK_HoaDon_PTTT 			FOREIGN KEY (Ma_PT) REFERENCES PTTT(Ma_PT),
    CONSTRAINT FK_HoaDon_KhachHang 		FOREIGN KEY (Ma_KH) REFERENCES KHACH_HANG(Ma_KH),
    CONSTRAINT FK_HoaDon_VCCN_SoHuu 	FOREIGN KEY (Ma_VCCN, Ma_KH) REFERENCES VOUCHER_CA_NHAN(Ma_VCCN, Ma_KH), -- Ràng buộc: Khách hàng đặt đơn phải chính là chủ sở hữu Ma_VCCN
    CONSTRAINT CHK_HoaDon_Tien 			CHECK (So_tien_giam >= 0 AND Tong_tien >= So_tien_giam), 
    CONSTRAINT CHK_HoaDon_Diem 			CHECK (Diem_tich_luy_nhan >= 0),
    CONSTRAINT CHK_HoaDon_TrangThai 	CHECK (Trang_thai IN ('GIO_HANG', 'CHO_POS_XAC_NHAN', 'DANG_CHUAN_BI', 'HOAN_TAT', 'DA_HUY'))
);
        
-- 16. Bảng CHI_TIET_HOA_DON (Thực thể yếu - Ràng buộc 1.3.a, 1.3.c)
CREATE TABLE CHI_TIET_HOA_DON (
    Ma_HD 		INT NOT NULL,
    Ma_chi_tiet INT NOT NULL,
    Ma_SP 		INT NOT NULL,
    Ma_size 	INT NULL,
    Dang_mon 	VARCHAR(20) NULL,
    So_luong 	INT NOT NULL DEFAULT 1,
    Don_gia 	DECIMAL(12, 2) NOT NULL,
    Thanh_tien 	DECIMAL(12, 2) NOT NULL DEFAULT 0, -- Thuộc tính dẫn xuất
    Ghi_chu 	VARCHAR(255) NULL,
    PRIMARY KEY (Ma_HD, Ma_chi_tiet),
    
    CONSTRAINT FK_CTHD_HoaDon 		FOREIGN KEY (Ma_HD) REFERENCES HOA_DON(Ma_HD) ON DELETE CASCADE,
    CONSTRAINT FK_CTHD_SanPham 		FOREIGN KEY (Ma_SP) REFERENCES SAN_PHAM(Ma_SP),
    CONSTRAINT FK_CTHD_ChonSize 	FOREIGN KEY (Ma_SP, Ma_size) REFERENCES GIA_SIZE(Ma_SP, Ma_size),
    CONSTRAINT CHK_CTHD_SoLuong 	CHECK (So_luong > 0),
    CONSTRAINT CHK_CTHD_DonGia 		CHECK (Don_gia >= 0 AND Thanh_tien >= 0),
    CONSTRAINT CHK_CTHD_DangMon 	CHECK (Dang_mon IN ('Đá', 'Nóng') OR Dang_mon IS NULL),
    CONSTRAINT CHK_CTHD_SizeVaDangMon CHECK (
        (Ma_size IS NULL AND Dang_mon IS NULL) OR 
        (Ma_size IS NOT NULL AND Dang_mon IS NOT NULL)
    )
);

-- 17. Bảng CHON_TOPPING
CREATE TABLE CHON_TOPPING (
    Ma_HD 		INT NOT NULL,
    Ma_chi_tiet INT NOT NULL,
    Ma_topping 	INT NOT NULL,
    Don_gia 	DECIMAL(12, 2) NOT NULL,
    So_luong 	INT NOT NULL DEFAULT 1,
    PRIMARY KEY (Ma_HD, Ma_chi_tiet, Ma_topping),
    
    CONSTRAINT FK_ChonTopping_CTHD 		FOREIGN KEY (Ma_HD, Ma_chi_tiet) REFERENCES CHI_TIET_HOA_DON(Ma_HD, Ma_chi_tiet) ON DELETE CASCADE,
    CONSTRAINT FK_ChonTopping_Topping 	FOREIGN KEY (Ma_topping) REFERENCES TOPPING(Ma_topping),
    CONSTRAINT CHK_ChonTopping_SoLuong 	CHECK (So_luong > 0),
    CONSTRAINT CHK_ChonTopping_DonGia 	CHECK (Don_gia > 0)
);

-- 18. Bảng LICH_SU_DIEM (Ràng buộc 1.3.i)
CREATE TABLE LICH_SU_DIEM (
    Ma_LS 			INT AUTO_INCREMENT PRIMARY KEY,
    Diem_thay_doi 	INT NOT NULL,
    Thoi_gian 		DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Noi_dung 		VARCHAR(255) NOT NULL,
    Ma_KH 			INT NOT NULL,
    Ma_HD 			INT UNIQUE NULL,
    Ma_VCCN 		INT UNIQUE NULL,
    
    CONSTRAINT FK_LSD_KhachHang FOREIGN KEY (Ma_KH) REFERENCES KHACH_HANG(Ma_KH),
    CONSTRAINT FK_LSD_HoaDon FOREIGN KEY (Ma_HD, Ma_KH) REFERENCES HOA_DON(Ma_HD, Ma_KH),
    CONSTRAINT FK_LSD_VCCN FOREIGN KEY (Ma_VCCN, Ma_KH) REFERENCES VOUCHER_CA_NHAN(Ma_VCCN, Ma_KH),
    CONSTRAINT CHK_LSD_LoaiTru_XOR CHECK (
        (Ma_HD IS NOT NULL AND Ma_VCCN IS NULL AND Diem_thay_doi > 0) OR
        (Ma_HD IS NULL AND Ma_VCCN IS NOT NULL AND Diem_thay_doi < 0)
    )
);



-- ===================================== PROCEDURE =======================================================


DELIMITER $$

-- =====================
-- 2.1 Các thủ tục để thêm (insert), sửa (update), xóa (delete) 
-- =====================


DROP PROCEDURE IF EXISTS SP_ThemMon$$
CREATE PROCEDURE SP_ThemMon(
    IN p_ma_hd      INT,
    IN p_ma_kh      INT,
    IN p_ma_sp      INT,
    IN p_ma_size    INT,
    IN p_dang_mon   VARCHAR(20),
    IN p_so_luong   INT,
    IN p_ghi_chu    VARCHAR(255)
)
BEGIN
    DECLARE v_ma_ct INT;
    
    -- Kiem tra ma hoa don, kh, sp có hợp lệ
    IF p_ma_hd IS NULL OR p_ma_hd <= 0 OR p_ma_kh IS NULL OR p_ma_kh <= 0 OR p_ma_sp IS NULL OR p_ma_sp <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ma hoa don, khach hang hoac san pham khong hop le';
    END IF;

	-- Kiểm tra số lượng
    IF p_so_luong IS NULL OR p_so_luong <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'So luong phai lon hon 0';
    END IF;

    -- Kiem tra hoa don ton tai
    IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong ton tai';
    END IF;

    -- Kiem tra quyen hoa đơn có thuộc khách hàng
    IF NOT EXISTS ( SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd AND Ma_KH = p_ma_kh) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong thuoc ve khach hang nay';
    END IF;

    -- Kiem tra san pham ton tai
    IF NOT EXISTS (SELECT 1 FROM SAN_PHAM WHERE Ma_SP = p_ma_sp) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'San pham khong ton tai';
    END IF;

    -- Tao ma chi tiet theo tung hoa don
    SELECT COALESCE(MAX(Ma_chi_tiet), 0) + 1 INTO v_ma_ct
		FROM CHI_TIET_HOA_DON WHERE Ma_HD = p_ma_hd;

    -- Them chi tiet - Don_gia va Thanh_tien se duoc trigger BEFORE INSERT tinh lai.
    INSERT INTO CHI_TIET_HOA_DON (
        Ma_HD, Ma_chi_tiet, Ma_SP,
        Ma_size, Dang_mon, So_luong,
        Don_gia, Thanh_tien, Ghi_chu)
		VALUES (p_ma_hd, v_ma_ct, p_ma_sp, p_ma_size, p_dang_mon, p_so_luong, 0, 0, p_ghi_chu);
	
    SELECT v_ma_ct AS MA_CHI_TIET;
END$$



DROP PROCEDURE IF EXISTS SP_SuaMon$$
CREATE PROCEDURE SP_SuaMon(
    IN p_ma_hd        INT,
    IN p_ma_kh        INT,
    IN p_ma_chi_tiet  INT,
    IN p_so_luong     INT,
    IN p_ghi_chu      VARCHAR(255)
)
BEGIN
    -- Kiểm tra mã hoá đơn, khách hàng và sản phẩm hợp lệ
    IF p_ma_hd IS NULL OR p_ma_hd <= 0 OR p_ma_kh IS NULL OR p_ma_kh <= 0 OR p_ma_chi_tiet IS NULL OR p_ma_chi_tiet <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ma hoa don, khach hang hoac chi tiet khong hop le';
    END IF;

	-- Kiểm tra số lượng
    IF p_so_luong IS NULL OR p_so_luong <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'So luong phai lon hon 0';
    END IF;

    -- Kiem tra hoa don ton tai
    IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong ton tai';
    END IF;

    -- Kiem tra quyen so huu hoá đơn - khách hàng
    IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd AND Ma_KH = p_ma_kh) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong thuoc ve khach hang nay';
    END IF;

    -- Kiem tra chi tiet hoa don
    IF NOT EXISTS (SELECT 1 FROM CHI_TIET_HOA_DON WHERE Ma_HD = p_ma_hd AND Ma_chi_tiet = p_ma_chi_tiet) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi tiet hoa don khong ton tai';
    END IF;

    -- Chỉ cập nhật số lượng và ghi chú
    UPDATE CHI_TIET_HOA_DON
		SET So_luong = p_so_luong, Ghi_chu = p_ghi_chu
		WHERE Ma_HD = p_ma_hd AND Ma_chi_tiet = p_ma_chi_tiet;
END$$


DROP PROCEDURE IF EXISTS SP_XoaMon$$
CREATE PROCEDURE SP_XoaMon(
    IN p_ma_hd        INT,
    IN p_ma_kh        INT,
    IN p_ma_chi_tiet  INT
)
BEGIN
    DECLARE v_trangthai_hd VARCHAR(30);

    -- Kiểm tra mã hoá đơn, khách hàng và sản phẩm hợp lệ
    IF p_ma_hd IS NULL OR p_ma_hd <= 0 OR p_ma_kh IS NULL OR p_ma_kh <= 0 OR p_ma_chi_tiet IS NULL OR p_ma_chi_tiet <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ma hoa don, khach hang hoac chi tiet khong hop le';
    END IF;

    -- Kiem tra hoa don ton tai
    IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong ton tai';
    END IF;

    -- Kiem tra quyen so huu hoá đơn - khách hàng
    IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd AND Ma_KH = p_ma_kh) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong thuoc ve khach hang nay';
    END IF;

    -- Kiem tra trang thai hoa don - hoá đơn đã thanh toán thì không thể sửa
    SELECT Trang_thai INTO v_trangthai_hd
		FROM HOA_DON WHERE Ma_HD = p_ma_hd;
    IF v_trangthai_hd <> 'GIO_HANG' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi duoc xoa mon khi hoa don o trang thai GIO_HANG';
    END IF;

    -- Kiem tra chi tiet ton tai
    IF NOT EXISTS (SELECT 1 FROM CHI_TIET_HOA_DON WHERE Ma_HD = p_ma_hd AND Ma_chi_tiet = p_ma_chi_tiet) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi tiet hoa don khong ton tai';
    END IF;

    -- Xoa chi tiet
    DELETE FROM CHI_TIET_HOA_DON
		WHERE Ma_HD = p_ma_hd AND Ma_chi_tiet = p_ma_chi_tiet;
END$$


-- =====================
-- 2.2 Các TRIGGER
-- =====================

-- ========
-- TRIGGER cho CHI TIẾT HOÁ ĐƠN
-- ========
DROP TRIGGER IF EXISTS TRG_CTHD_Before_insert$$
CREATE TRIGGER TRG_CTHD_Before_insert 		-- Lược bỏ vài kiểm tra cơ bản nếu đã có trong lệnh tạo bảng
BEFORE INSERT ON CHI_TIET_HOA_DON
FOR EACH ROW 
BEGIN
	DECLARE v_trangthai_hd 	VARCHAR(30);
    DECLARE v_trangthai_sp 	VARCHAR(50);
    DECLARE v_loai_sp 		VARCHAR(20);
    DECLARE v_don_gia 		DECIMAL(12,2);
    
	-- Kiểm tra mã Hoá đơn
    IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = NEW.Ma_HD) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong ton tai';
	END IF;
    
	-- Kiểm tra chỉ thêm chi tiết khi đơn hàng vẫn còn là giỏ hàng
    SELECT Trang_thai INTO v_trangthai_hd FROM HOA_DON WHERE Ma_HD = NEW.Ma_HD;
	IF v_trangthai_hd <> "GIO_HANG" THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong the them vao gio hang vi Don hang da/dang duoc xu ly';
	END IF;

    -- Kiểm tra sản phẩm
    IF NOT EXISTS (SELECT 1 FROM SAN_PHAM WHERE Ma_SP = NEW.Ma_SP) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'San pham khong ton tai';
    END IF;
	
    SELECT Trang_thai, Loai_SP INTO v_trangthai_sp, v_loai_sp
		FROM SAN_PHAM WHERE Ma_SP = NEW.Ma_SP;
    IF v_trangthai_sp <> 'Đang bán' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'San pham hien khong duoc ban';
    END IF;

    -- Kiểm tra 2 loại sản phẩm
    IF v_loai_sp = 'MON_NUOC' THEN
        -- Đảm bảo món nước đúng bảng
        IF NOT EXISTS (SELECT 1 FROM MON_NUOC WHERE Ma_SP = NEW.Ma_SP) 
			OR EXISTS (SELECT 1 FROM BANH_NGOT WHERE Ma_SP = NEW.Ma_SP) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Thong tin phan loai mon nuoc khong hop le';
        END IF;

        -- Món nước bắt buộc có chọn size và dạng món
        IF NEW.Ma_size IS NULL THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Mon nuoc bat buoc phai chon size';
        END IF;

        IF NEW.Dang_mon IS NULL OR NEW.Dang_mon NOT IN ('Đá', 'Nóng') THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Dang mon chi duoc chon Da hoac Nong';
        END IF;

        -- Kiểm tra khớp size vs món nước
        IF NOT EXISTS (SELECT 1 FROM GIA_SIZE WHERE Ma_SP = NEW.Ma_SP AND Ma_size = NEW.Ma_size) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Size khong hop le voi mon nuoc nay';
        END IF;

        -- Lấy giá từ bảng giá size
        SELECT Gia_ban INTO v_don_gia FROM GIA_SIZE WHERE Ma_SP = NEW.Ma_SP AND Ma_size = NEW.Ma_size;
	
    ELSEIF v_loai_sp = 'BANH_NGOT' THEN
        -- Đảm bảo món nước đúng bảng
        IF NOT EXISTS ( SELECT 1 FROM BANH_NGOT WHERE Ma_SP = NEW.Ma_SP) 
          OR EXISTS (SELECT 1 FROM MON_NUOC WHERE Ma_SP = NEW.Ma_SP) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Thong tin phan loai banh ngot khong hop le';
        END IF;

        -- Bánh ngọt không có size và dạng món
        IF NEW.Ma_size IS NOT NULL OR NEW.Dang_mon IS NOT NULL THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Banh ngot khong duoc chon size hoac dang mon';
        END IF;

		SELECT Don_gia INTO v_don_gia FROM BANH_NGOT WHERE Ma_SP = NEW.Ma_SP;
    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Loai san pham khong hop le';
    END IF;

    -- Cập nhật đơn giá
    SET NEW.Don_gia = v_don_gia;

    -- Tính thành tiền (Topping được tính vào sau khi chọn xong sản phẩm)
    SET NEW.Thanh_tien = NEW.Don_gia * NEW.So_luong;
END$$

DROP TRIGGER IF EXISTS TRG_CTHD_Before_update$$
CREATE TRIGGER TRG_CTHD_Before_update
BEFORE UPDATE ON CHI_TIET_HOA_DON
FOR EACH ROW 
BEGIN
	DECLARE v_trangthai_hd VARCHAR(30);
    DECLARE v_trangthai_sp VARCHAR(50);
    DECLARE v_loai_sp VARCHAR(20);
    DECLARE v_tong_topping DECIMAL(12,2) DEFAULT 0;

    -- Điều kiện không được thay đỗi ID các mục và vài thông tin cơ bản
    IF NOT (NEW.Ma_HD <=> OLD.Ma_HD) OR NOT (NEW.Ma_chi_tiet <=> OLD.Ma_chi_tiet) OR NOT (NEW.Ma_SP <=> OLD.Ma_SP)
	  OR NOT (NEW.Ma_size <=> OLD.Ma_size) OR NOT (NEW.Dang_mon <=> OLD.Dang_mon) OR NOT (NEW.Don_gia <=> OLD.Don_gia) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong duoc thay doi ma, cau hinh hoac don gia mon da them';
    END IF;

    -- Kiểm tra trạng thái hoá đơn
    SELECT Trang_thai INTO v_trangthai_hd FROM HOA_DON WHERE Ma_HD = OLD.Ma_HD;
    IF v_trangthai_hd <> 'GIO_HANG' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong the sua mon khi hoa don da/dang duoc xu ly';
    END IF;

    SELECT Loai_SP INTO v_loai_sp FROM SAN_PHAM WHERE Ma_SP = OLD.Ma_SP;
    -- Tinh thanh tien
    IF v_loai_sp = 'MON_NUOC' THEN
        -- Lay tong tien topping
        SELECT COALESCE(SUM(Don_gia * So_luong), 0) INTO v_tong_topping FROM CHON_TOPPING
			WHERE Ma_HD = OLD.Ma_HD AND Ma_chi_tiet = OLD.Ma_chi_tiet;
		SET NEW.Thanh_tien = (OLD.Don_gia + v_tong_topping) * NEW.So_luong;
    ELSEIF v_loai_sp = 'BANH_NGOT' THEN
        SET NEW.Thanh_tien = OLD.Don_gia * NEW.So_luong;
    END IF;
END$$

DROP TRIGGER IF EXISTS TRG_CTHD_After_insert$$
CREATE TRIGGER TRG_CTHD_After_insert
AFTER INSERT ON CHI_TIET_HOA_DON
FOR EACH ROW
BEGIN
    UPDATE HOA_DON
    SET Tong_tien = (SELECT COALESCE(SUM(Thanh_tien), 0)
					 FROM CHI_TIET_HOA_DON WHERE Ma_HD = NEW.Ma_HD)
    WHERE Ma_HD = NEW.Ma_HD;
END$$


DROP TRIGGER IF EXISTS TRG_CTHD_After_update$$
CREATE TRIGGER TRG_CTHD_After_update
AFTER UPDATE ON CHI_TIET_HOA_DON
FOR EACH ROW
BEGIN
    IF NEW.Thanh_tien <> OLD.Thanh_tien THEN
        UPDATE HOA_DON
        SET Tong_tien = (SELECT COALESCE(SUM(Thanh_tien), 0)
						 FROM CHI_TIET_HOA_DON WHERE Ma_HD = NEW.Ma_HD)
        WHERE Ma_HD = NEW.Ma_HD;
    END IF;
END$$


DROP TRIGGER IF EXISTS TRG_CTHD_After_delete$$
CREATE TRIGGER TRG_CTHD_After_delete
AFTER DELETE ON CHI_TIET_HOA_DON
FOR EACH ROW
BEGIN
    UPDATE HOA_DON
    SET Tong_tien = (SELECT COALESCE(SUM(Thanh_tien), 0)
					 FROM CHI_TIET_HOA_DON WHERE Ma_HD = OLD.Ma_HD)
    WHERE Ma_HD = OLD.Ma_HD;
END$$

DROP TRIGGER IF EXISTS TRG_CTHD_Before_delete$$
CREATE TRIGGER TRG_CTHD_Before_delete
BEFORE DELETE ON CHI_TIET_HOA_DON
FOR EACH ROW
BEGIN
    DECLARE v_trangthai_hd VARCHAR(30);

    SELECT Trang_thai INTO v_trangthai_hd
		FROM HOA_DON WHERE Ma_HD = OLD.Ma_HD;
    IF v_trangthai_hd <> 'GIO_HANG' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
            'Chi duoc xoa mon khi hoa don o trang thai GIO_HANG';
    END IF;
END$$

-- ========
-- TRIGGER cho CHON_TOPPING
-- ========
DROP TRIGGER IF EXISTS TRG_TOPPING_Before_insert$$
CREATE TRIGGER TRG_TOPPING_Before_insert
BEFORE INSERT ON CHON_TOPPING
FOR EACH ROW
BEGIN
    DECLARE v_trangthai_hd VARCHAR(30);
    DECLARE v_loai_sp VARCHAR(20);
    DECLARE v_don_gia DECIMAL(12,2);

    -- Kiểm tra chi tiết hoá đơn
    IF NOT EXISTS (SELECT 1 FROM CHI_TIET_HOA_DON WHERE Ma_HD = NEW.Ma_HD AND Ma_chi_tiet = NEW.Ma_chi_tiet) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi tiet hoa don khong ton tai';
    END IF;

    SELECT hd.Trang_thai, sp.Loai_SP INTO v_trangthai_hd, v_loai_sp
    FROM CHI_TIET_HOA_DON c JOIN HOA_DON hd ON c.Ma_HD = hd.Ma_HD 
							JOIN SAN_PHAM sp ON c.Ma_SP = sp.Ma_SP
    WHERE c.Ma_HD = NEW.Ma_HD AND c.Ma_chi_tiet = NEW.Ma_chi_tiet;

    -- Điều kiện chỉ được chọn topping khi đơn chưa xử lý
    IF v_trangthai_hd <> 'GIO_HANG' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong the them topping vao hoa don da/dang duoc xu ly';
    END IF;

    -- Điều kiện chọn topping cho món nước
    IF v_loai_sp <> 'MON_NUOC' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi mon nuoc moi duoc phep chon topping';
    END IF;

    -- Kiểm tra topping tồn tại
    IF NOT EXISTS (SELECT 1 FROM TOPPING WHERE Ma_topping = NEW.Ma_topping) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Topping khong ton tai';
    END IF;

    -- 7. Lay don gia topping tu CSDL
    SELECT Don_gia INTO v_don_gia
		FROM TOPPING WHERE Ma_topping = NEW.Ma_topping;

    SET NEW.Don_gia = v_don_gia;
END$$

DROP TRIGGER IF EXISTS TRG_TOPPING_Before_update$$
CREATE TRIGGER TRG_TOPPING_Before_update
BEFORE UPDATE ON CHON_TOPPING
FOR EACH ROW
BEGIN
    DECLARE v_trangthai_hd VARCHAR(30);

    -- Điều kiện không được thay đổi ID các thành phần
    IF NEW.Ma_HD <> OLD.Ma_HD OR NEW.Ma_chi_tiet <> OLD.Ma_chi_tiet OR NEW.Ma_topping <> OLD.Ma_topping OR NEW.Don_gia <> OLD.Don_gia THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong duoc thay doi topping, chi tiet hoa don hoac don gia';
    END IF;

	SELECT Trang_thai INTO v_trangthai_hd
	FROM HOA_DON
	WHERE Ma_HD = OLD.Ma_HD;

	IF v_trangthai_hd <> 'GIO_HANG' THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Khong the sua topping khi hoa don da/dang duoc xu ly';
	END IF;

    -- Giữ nguyên đơn giá
    SET NEW.Don_gia = OLD.Don_gia;

END$$

DROP TRIGGER IF EXISTS TRG_TOPPING_After_insert$$
CREATE TRIGGER TRG_TOPPING_After_insert
AFTER INSERT ON CHON_TOPPING
FOR EACH ROW
BEGIN
    UPDATE CHI_TIET_HOA_DON
		SET So_luong = So_luong
		WHERE Ma_HD = NEW.Ma_HD AND Ma_chi_tiet = NEW.Ma_chi_tiet;
END$$

DROP TRIGGER IF EXISTS TRG_TOPPING_After_update$$
CREATE TRIGGER TRG_TOPPING_After_update
AFTER UPDATE ON CHON_TOPPING
FOR EACH ROW
BEGIN
    UPDATE CHI_TIET_HOA_DON
		SET So_luong = So_luong
		WHERE Ma_HD = NEW.Ma_HD AND Ma_chi_tiet = NEW.Ma_chi_tiet;
END$$

DROP TRIGGER IF EXISTS TRG_TOPPING_After_delete$$
CREATE TRIGGER TRG_TOPPING_After_delete
AFTER DELETE ON CHON_TOPPING
FOR EACH ROW
BEGIN
    UPDATE CHI_TIET_HOA_DON
		SET So_luong = So_luong
		WHERE Ma_HD = OLD.Ma_HD AND Ma_chi_tiet = OLD.Ma_chi_tiet;
END$$



-- ==========
-- TRIGGER HOA_DON
-- ==========
DROP TRIGGER IF EXISTS TRG_HoaDon_Before_update$$
CREATE TRIGGER TRG_HoaDon_Before_update				-- chủ yếu để thay đổi vccn
BEFORE UPDATE ON HOA_DON
FOR EACH ROW
BEGIN
    DECLARE v_trangthai_vccn VARCHAR(30);
    DECLARE v_hsd DATETIME;
    DECLARE v_dieu_kien DECIMAL(12,2);
    DECLARE v_phan_tram DECIMAL(5,2);
    DECLARE v_giam_toi_da DECIMAL(12,2);
    DECLARE v_tong_tien DECIMAL(12,2);

    -- Không cho sửa hóa đơn đã kết thúc
    IF OLD.Trang_thai IN ('HOAN_TAT', 'DA_HUY') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don da ket thuc, khong the cap nhat';
    END IF;

    -- Không thay đổi thông tin định danh hóa đơn
    IF NOT (NEW.Ma_HD <=> OLD.Ma_HD) OR NOT (NEW.Ma_KH <=> OLD.Ma_KH) OR NOT (NEW.Ma_CN <=> OLD.Ma_CN) OR NOT (NEW.Ngay_tao <=> OLD.Ngay_tao) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong duoc thay doi thong tin co ban cua hoa don';
    END IF;

    -- Điều kiện không cho đổi voucher khi đơn hàng đã/đang được xử lý
    IF OLD.Trang_thai <> 'GIO_HANG' AND NEW.Trang_thai <> 'DA_HUY' AND NOT (NEW.Ma_VCCN <=> OLD.Ma_VCCN) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong duoc thay doi voucher khi don hang da gui';
    END IF;

	-- Điều kiện không đổi phương thức thanh toán
	IF OLD.Trang_thai <> 'GIO_HANG' AND NOT (NEW.Ma_PT <=> OLD.Ma_PT) THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Khong duoc thay doi phuong thuc thanh toan sau khi gui don';
	END IF;

    -- Xử lý hủy hóa đơn: giải phóng voucher
    IF NEW.Trang_thai = 'DA_HUY' THEN
        SET NEW.Ma_VCCN = NULL;
        SET NEW.So_tien_giam = 0;
        SET NEW.Diem_tich_luy_nhan = 0;
    ELSE
        -- Kiểm tra voucher thuộc về đúng khách hàng
        IF NEW.Ma_VCCN IS NOT NULL THEN
            IF NOT EXISTS (SELECT 1 FROM VOUCHER_CA_NHAN WHERE Ma_VCCN = NEW.Ma_VCCN AND Ma_KH = NEW.Ma_KH) THEN
                SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Voucher khong thuoc ve khach hang';
            END IF;

            -- Lấy thông tin voucher
            SELECT vc.Trang_thai, vc.HSD, v.Dieu_kien, v.Phan_tram_giam, v.Giam_toi_da
				INTO v_trangthai_vccn, v_hsd, v_dieu_kien, v_phan_tram, v_giam_toi_da
            FROM VOUCHER_CA_NHAN vc JOIN VOUCHER v ON vc.Ma_Voucher = v.Ma_Voucher
            WHERE vc.Ma_VCCN = NEW.Ma_VCCN AND vc.Ma_KH = NEW.Ma_KH;

            -- Voucher phải chưa sử dụng
            IF v_trangthai_vccn <> 'CHUA_SU_DUNG' THEN
                SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Voucher da duoc su dung hoac khong con hieu luc';
            END IF;

            -- Kiểm tra hạn sử dụng
            IF NEW.Ngay_tao > v_hsd THEN
                SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Voucher da het han su dung';
            END IF;
            
			-- Tính lại tổng tiền từ các chi tiết hóa đơn
			SELECT COALESCE(SUM(Thanh_tien), 0) INTO v_tong_tien
				FROM CHI_TIET_HOA_DON WHERE Ma_HD = OLD.Ma_HD;
				SET NEW.Tong_tien = v_tong_tien;

            -- Kiểm tra điều kiện đơn hàng: nếu không đủ điều kiện thì bỏ ra
            IF NEW.Tong_tien < v_dieu_kien THEN
                IF NEW.Ma_VCCN <=> OLD.Ma_VCCN THEN 	-- nếu đơn kh còn đủ điều kiện thì bỏ vccn ra ngoài
                    SET NEW.Ma_VCCN = NULL;
                    SET NEW.So_tien_giam = 0;
                ELSE
                    SIGNAL SQLSTATE '45000'
                    SET MESSAGE_TEXT = 'Don hang chua dat dieu kien ap dung voucher';
                END IF;
            ELSE
                -- Tính số tiền giảm
                SET NEW.So_tien_giam = LEAST(ROUND(NEW.Tong_tien * v_phan_tram / 100, 2), v_giam_toi_da);
            END IF;
        ELSE
            SET NEW.So_tien_giam = 0;
        END IF;
    END IF;

    -- Không cho gửi hóa đơn rỗng hoặc chưa chọn phương thức thanh toán
    IF NEW.Trang_thai IN ('CHO_POS_XAC_NHAN', 'DANG_CHUAN_BI', 'HOAN_TAT') THEN        -- tức là khi hoàn tất thì sẽ update trạng thái -> cần kiểm tra lại đơn
        IF NOT EXISTS (SELECT 1 FROM CHI_TIET_HOA_DON WHERE Ma_HD = NEW.Ma_HD) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Hoa don phai co it nhat mot mon hang';
        END IF;
        IF NEW.Ma_PT IS NULL THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Vui long chon phuong thuc thanh toan';
        END IF;
    END IF;

    -- Tính điểm nhận khi hóa đơn hoàn tất
    IF NEW.Trang_thai = 'HOAN_TAT' THEN
        SET NEW.Diem_tich_luy_nhan = FLOOR((NEW.Tong_tien - NEW.So_tien_giam) / 10000);
    ELSE
        SET NEW.Diem_tich_luy_nhan = 0;
    END IF;
END$$


-- AFTER UPDATE: Cập nhật voucher và điểm thưởng
DROP TRIGGER IF EXISTS TRG_HoaDon_After_update$$
CREATE TRIGGER TRG_HoaDon_After_update
AFTER UPDATE ON HOA_DON
FOR EACH ROW
BEGIN
    -- Khi hóa đơn hoàn tất -> đánh dấu voucher đã sử dụng
    IF OLD.Trang_thai <> 'HOAN_TAT' AND NEW.Trang_thai = 'HOAN_TAT' THEN
        IF NEW.Ma_VCCN IS NOT NULL THEN
            UPDATE VOUCHER_CA_NHAN SET Trang_thai = 'DA_SU_DUNG'
            WHERE Ma_VCCN = NEW.Ma_VCCN AND Ma_KH = NEW.Ma_KH AND Trang_thai = 'CHUA_SU_DUNG';
        END IF;

        -- Cộng điểm và ghi lịch sử
        IF NEW.Diem_tich_luy_nhan > 0 THEN
            UPDATE KHACH_HANG
            SET Diem_tich_luy = Diem_tich_luy + NEW.Diem_tich_luy_nhan
            WHERE Ma_KH = NEW.Ma_KH;

            INSERT INTO LICH_SU_DIEM (Diem_thay_doi, Noi_dung, Ma_KH, Ma_HD, Ma_VCCN)
            VALUES (NEW.Diem_tich_luy_nhan, CONCAT('Tich diem tu hoa don ', NEW.Ma_HD), NEW.Ma_KH, NEW.Ma_HD, NULL);
        END IF;
    END IF;

    -- Khi hóa đơn bị hủy: trả voucher về trạng thái chưa sử dụng
    IF OLD.Trang_thai <> 'DA_HUY' AND NEW.Trang_thai = 'DA_HUY' AND OLD.Ma_VCCN IS NOT NULL THEN
        UPDATE VOUCHER_CA_NHAN
        SET Trang_thai = 'CHUA_SU_DUNG'
        WHERE Ma_VCCN = OLD.Ma_VCCN AND Ma_KH = OLD.Ma_KH;

    END IF;

END$$




-- ===============================
-- PROD hỗ trợ
-- ===============================

DROP PROCEDURE IF EXISTS SP_DoiVoucher$$
CREATE PROCEDURE SP_DoiVoucher(
    IN p_ma_kh INT,
    IN p_ma_voucher INT
)
BEGIN
    DECLARE v_diem_hien_tai INT;
    DECLARE v_diem_doi INT;
    DECLARE v_so_ngay INT;
    DECLARE v_ma_vccn INT;
    DECLARE v_ngay_doi DATETIME;

    -- Nếu có lỗi thì hoàn tác toàn bộ
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_ma_kh IS NULL OR p_ma_voucher IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ma khach hang hoac voucher khong hop le';
    END IF;

	IF NOT EXISTS (SELECT 1 FROM KHACH_HANG WHERE Ma_KH = p_ma_kh) OR NOT EXISTS (SELECT 1 FROM VOUCHER WHERE Ma_Voucher = p_ma_voucher) THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khach hang hoac Voucher khong ton tai';
	END IF;

    START TRANSACTION;
    -- Lấy điểm khách hàng và khóa dòng
    SELECT Diem_tich_luy INTO v_diem_hien_tai
    FROM KHACH_HANG WHERE Ma_KH = p_ma_kh
    FOR UPDATE;

    -- Lấy thông tin voucher
    SELECT Diem_doi, Tgian_hieu_luc INTO v_diem_doi, v_so_ngay
    FROM VOUCHER WHERE Ma_Voucher = p_ma_voucher;

    -- Kiểm tra điểm
    IF v_diem_hien_tai < v_diem_doi THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khach hang khong du diem de doi voucher';
    END IF;

    -- Trừ điểm
    UPDATE KHACH_HANG SET Diem_tich_luy = Diem_tich_luy - v_diem_doi
    WHERE Ma_KH = p_ma_kh;

    SET v_ngay_doi = NOW();
    INSERT INTO VOUCHER_CA_NHAN (Ngay_doi, HSD, Trang_thai, Ma_Voucher, Ma_KH)
    VALUES (v_ngay_doi, DATE_ADD(v_ngay_doi, INTERVAL v_so_ngay DAY),n'CHUA_SU_DUNG', p_ma_voucher, p_ma_kh);

    SET v_ma_vccn = LAST_INSERT_ID();

    -- Ghi lịch sử trừ điểm
    INSERT INTO LICH_SU_DIEM (Diem_thay_doi, Noi_dung,Ma_KH, Ma_HD, Ma_VCCN)
    VALUES (-v_diem_doi,'Doi diem lay voucher', p_ma_kh, NULL, v_ma_vccn);

    COMMIT;
    -- Trả mã voucher cá nhân vừa tạo
    SELECT v_ma_vccn AS Ma_VCCN_moi;
END$$



-- ---------------------------------------------------------------------
-- TRIGGER: chỉ cho tạo hóa đơn ở chi nhánh đang "Mở cửa"
-- Ràng buộc nghiệp vụ liên quan tới bảng khác (CHI_NHANH) nên CHECK không làm được.
-- Thao tác DML có thể vi phạm: INSERT vào HOA_DON (UPDATE đã bị trigger cũ chặn đổi Ma_CN).
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS TRG_HoaDon_Before_insert$$
CREATE TRIGGER TRG_HoaDon_Before_insert
BEFORE INSERT ON HOA_DON
FOR EACH ROW
BEGIN
    DECLARE v_trang_thai_cn VARCHAR(50);

    IF NEW.Trang_thai <> 'GIO_HANG' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don moi phai o trang thai GIO_HANG';
    END IF;

    SELECT Trang_thai INTO v_trang_thai_cn
    FROM CHI_NHANH WHERE Ma_CN = NEW.Ma_CN;

    IF v_trang_thai_cn IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi nhanh khong ton tai';
    END IF;

    IF v_trang_thai_cn <> 'Mở cửa' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi nhanh khong mo cua, khong the tao hoa don';
    END IF;
END$$

-- Không xóa vật lý hóa đơn; sử dụng trạng thái DA_HUY.
DROP TRIGGER IF EXISTS TRG_HoaDon_Before_delete$$
CREATE TRIGGER TRG_HoaDon_Before_delete
BEFORE DELETE ON HOA_DON
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Khong duoc xoa hoa don, vui long huy don';
END$$



-- ===================================================
-- 2.3 Thủ tục liên quan đến truy vấn
-- ===================================================
DROP PROCEDURE IF EXISTS SP_XemChiTietGioHang$$
CREATE PROCEDURE SP_XemChiTietGioHang(IN p_ma_kh INT, IN p_ma_hd INT)
BEGIN
	IF p_ma_kh IS NULL OR p_ma_hd IS NULL THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ma hoa don va khach hang khong duoc de trong';
	END IF;
    
--     IF NOT EXISTS (SELECT 1 FROM HOA_DON WHERE Ma_HD = p_ma_hd AND MA_KH = p_ma_kh) THEN
-- 		SIGNAL SQLSTATE '45000'
--         SET MESSAGE_TEXT  = 'Ma hoa don/Ma khach hang khong ton tai';
-- 	END IF;
    -- -> cho trả bảng rỗng

    WITH BANG_TOPPING AS (SELECT ctp.Ma_HD, ctp.Ma_chi_tiet, GROUP_CONCAT(CONCAT(tp.Ten_topping, ' x', ctp.So_luong) ORDER BY tp.Ten_topping SEPARATOR ', ') AS Danh_sach_topping
        FROM CHON_TOPPING ctp JOIN TOPPING tp ON ctp.Ma_topping = tp.Ma_topping
        GROUP BY ctp.Ma_HD, ctp.Ma_chi_tiet
    )
    
    SELECT cthd.Ma_HD, cthd.Ma_chi_tiet, cthd.Ma_SP, cthd.Ma_size, hd.So_tien_giam, hd.Tong_tien, hd.Trang_thai, cthd.So_luong,
		   cthd.Don_gia, cthd.Thanh_tien, cthd.Ghi_chu, cthd.Dang_mon, sp.Ten_SP, kt.Ten_size, btp.Danh_sach_topping
	FROM HOA_DON hd JOIN CHI_TIET_HOA_DON cthd 	ON hd.Ma_HD = cthd.Ma_HD
					JOIN SAN_PHAM sp 			ON cthd.Ma_SP = sp.Ma_SP
                    LEFT JOIN KICH_THUOC kt 	ON cthd.Ma_size = kt.Ma_size
                    LEFT JOIN BANG_TOPPING btp	ON cthd.Ma_HD = btp.Ma_HD AND cthd.Ma_chi_tiet = btp.Ma_chi_tiet
	WHERE hd.Ma_HD = p_ma_hd AND hd.Ma_KH = p_ma_kh
	ORDER BY sp.Ten_SP ASC;
END$$


DROP PROCEDURE IF EXISTS SP_ThongKeMonDaMua$$
CREATE PROCEDURE SP_ThongKeMonDaMua(
    IN p_ma_kh INT,
    IN p_tu_ngay DATE,
    IN p_den_ngay DATE,
    IN p_so_luong_toi_thieu INT
)
BEGIN
	IF p_tu_ngay IS NOT NULL AND p_den_ngay IS NOT NULL AND p_tu_ngay > p_den_ngay THEN
		SIGNAL SQLSTATE '45000'
		SET MESSAGE_TEXT = 'Khoang ngay khong hop le';
	END IF;

    SELECT
        sp.Ma_SP, sp.Ten_SP,
        SUM(cthd.So_luong) AS Tong_so_luong_mua,
        COUNT(DISTINCT hd.Ma_HD) AS So_hoa_don,
        SUM(cthd.Thanh_tien) AS Tong_tien_mua,
        MAX(hd.Ngay_tao) AS Lan_mua_gan_nhat
    FROM HOA_DON hd JOIN CHI_TIET_HOA_DON cthd 	ON hd.Ma_HD = cthd.Ma_HD
					JOIN SAN_PHAM sp			ON cthd.Ma_SP = sp.Ma_SP
    WHERE hd.Ma_KH = p_ma_kh AND hd.Trang_thai = 'HOAN_TAT' AND (p_tu_ngay IS NULL OR hd.Ngay_tao >= p_tu_ngay) 
		  AND (p_den_ngay IS NULL OR hd.Ngay_tao < DATE_ADD(p_den_ngay, INTERVAL 1 DAY))
    GROUP BY sp.Ma_SP, sp.Ten_SP
    HAVING p_so_luong_toi_thieu IS NULL
        OR SUM(cthd.So_luong) >= p_so_luong_toi_thieu
    ORDER BY Tong_so_luong_mua DESC, sp.Ten_SP ASC;
END$$

-- ============================
-- 2.4 Viết 2 Function
-- ============================

DROP FUNCTION IF EXISTS FN_DemVoucherKhaDung$$
CREATE FUNCTION FN_DemVoucherKhaDung(f_ma_kh INT) RETURNS INT 
READS SQL DATA
BEGIN
	DECLARE dem 		INT DEFAULT 0;
    DECLARE flag 		INT DEFAULT 0;
    DECLARE han_sd 		DATETIME;
    DECLARE trang_thai 	VARCHAR(30);
    
    DECLARE cur_vccn CURSOR FOR
		SELECT 	vc.HSD, vc.Trang_thai
		FROM 	VOUCHER_CA_NHAN vc
		WHERE 	vc.Ma_KH = f_ma_kh;
	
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
		FETCH cur_vccn INTO han_sd, trang_thai;
        IF flag = 1 THEN
			LEAVE Vong_lap;
		END IF;
        
        IF han_sd >= NOW() AND trang_thai = 'CHUA_SU_DUNG' THEN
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
    DECLARE trang_thai 	VARCHAR(30);
    
    DECLARE cur_hd CURSOR FOR
		SELECT hd.Tong_tien, hd.So_tien_giam, hd.Trang_thai
        FROM HOA_DON hd WHERE hd.Ma_KH = f_ma_kh;
	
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
		FETCH cur_hd INTO tongtien, tiengiam, trang_thai;
        IF flag = 1 THEN
			LEAVE Vong_lap;
		END IF;
        
        IF trang_thai = 'HOAN_TAT' THEN
			SET tongchitieu = tongchitieu + tongtien - tiengiam;
		END IF;
	END LOOP;
    
	CLOSE cur_hd;
	
    RETURN tongchitieu;
END$$


DROP PROCEDURE IF EXISTS SP_XemVoucherCoTheDung$$
CREATE PROCEDURE SP_XemVoucherCoTheDung(
    IN p_ma_kh INT,
    IN p_ma_hd INT
)
BEGIN
    DECLARE v_tong_tien DECIMAL(12,2);

    -- Kiem tra tham so
    IF p_ma_kh IS NULL OR p_ma_hd IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thong tin dau vao khong hop le';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM KHACH_HANG
        WHERE Ma_KH = p_ma_kh
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khach hang khong ton tai';
    END IF;

    -- Kiem tra hoa don thuoc ve khach hang
    IF NOT EXISTS (
        SELECT 1 FROM HOA_DON
        WHERE Ma_HD = p_ma_hd AND Ma_KH = p_ma_kh
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Hoa don khong ton tai hoac khong thuoc ve khach hang';
    END IF;

    -- Lay tong tien cua hoa don
    SELECT Tong_tien INTO v_tong_tien
    FROM HOA_DON
    WHERE Ma_HD = p_ma_hd AND Ma_KH = p_ma_kh;

    -- Tong so voucher so huu va du dieu kien
    SELECT (
        SELECT COUNT(*)
        FROM VOUCHER_CA_NHAN
        WHERE Ma_KH = p_ma_kh
    ) AS Tong_voucher_so_huu, COUNT(*) AS So_voucher_du_dieu_kien
    FROM VOUCHER_CA_NHAN vc
    JOIN VOUCHER v ON vc.Ma_Voucher = v.Ma_Voucher
    WHERE vc.Ma_KH = p_ma_kh
        AND vc.Trang_thai = 'CHUA_SU_DUNG'
        AND vc.HSD >= NOW()
        AND v_tong_tien >= v.Dieu_kien
        AND NOT EXISTS (
            SELECT 1 FROM HOA_DON hd
            WHERE hd.Ma_VCCN = vc.Ma_VCCN
                AND hd.Ma_HD <> p_ma_hd
        );

    -- Danh sach voucher du dieu kien
    SELECT vc.Ma_VCCN, v.Ten_Voucher,
        v.Phan_tram_giam, v.Giam_toi_da,
        v.Dieu_kien, vc.HSD,
        LEAST(
            ROUND(v_tong_tien * v.Phan_tram_giam / 100, 2),
            v.Giam_toi_da
        ) AS So_tien_giam_du_kien
    FROM VOUCHER_CA_NHAN vc JOIN VOUCHER v ON vc.Ma_Voucher = v.Ma_Voucher
    WHERE vc.Ma_KH = p_ma_kh
        AND vc.Trang_thai = 'CHUA_SU_DUNG'
        AND vc.HSD >= NOW()
        AND v_tong_tien >= v.Dieu_kien
        AND NOT EXISTS (
            SELECT 1 FROM HOA_DON hd
            WHERE hd.Ma_VCCN = vc.Ma_VCCN
                AND hd.Ma_HD <> p_ma_hd
        )

    ORDER BY So_tien_giam_du_kien DESC, vc.HSD ASC;
END$$

DROP PROCEDURE IF EXISTS SP_BaoCaoCa$$
CREATE PROCEDURE SP_BaoCaoCa(
    IN p_ma_cn              INT,
    IN p_ngay               DATE,
    IN p_gio_bat_dau        TIME,
    IN p_gio_ket_thuc       TIME,
    IN p_doanh_thu_toi_thieu DECIMAL(12,2)   -- có thể NULL: chỉ hiện PTTT có doanh thu >= giá trị này
)
BEGIN
    DECLARE v_tu  DATETIME;
    DECLARE v_den DATETIME;
 
    IF p_ma_cn IS NULL OR p_ngay IS NULL OR p_gio_bat_dau IS NULL OR p_gio_ket_thuc IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thieu chi nhanh, ngay hoac gio cua ca';
    END IF;
 
    IF p_gio_bat_dau >= p_gio_ket_thuc THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Gio bat dau ca phai truoc gio ket thuc ca';
    END IF;
 
    IF p_doanh_thu_toi_thieu IS NOT NULL AND p_doanh_thu_toi_thieu < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Doanh thu toi thieu khong duoc am';
    END IF;
 
    IF NOT EXISTS (SELECT 1 FROM CHI_NHANH WHERE Ma_CN = p_ma_cn) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Chi nhanh khong ton tai';
    END IF;
 
    SET v_tu  = TIMESTAMP(p_ngay, p_gio_bat_dau);
    SET v_den = TIMESTAMP(p_ngay, p_gio_ket_thuc);
 
    -- (1) Tổng hợp cả ca
    SELECT cn.Ten_CN,
           v_tu                                          AS Tu_gio,
           v_den                                         AS Den_gio,
           COUNT(hd.Ma_HD)                               AS So_bill,
           COALESCE(SUM(hd.Tong_tien), 0)                AS Tong_truoc_giam,
           COALESCE(SUM(hd.So_tien_giam), 0)             AS Tong_giam_gia,
           COALESCE(SUM(hd.Tong_tien - hd.So_tien_giam), 0) AS Tong_thuc_thu,
           COUNT(hd.Ma_VCCN)                             AS So_bill_dung_voucher
    FROM CHI_NHANH cn
    LEFT JOIN HOA_DON hd ON hd.Ma_CN = cn.Ma_CN
                        AND hd.Trang_thai = 'HOAN_TAT'
                        AND hd.Ngay_tao >= v_tu AND hd.Ngay_tao < v_den
    WHERE cn.Ma_CN = p_ma_cn
    GROUP BY cn.Ma_CN, cn.Ten_CN;
 
    -- (2) Doanh thu theo phương thức thanh toán
    SELECT pt.Ma_PT,
           pt.Ten_PT,
           COUNT(hd.Ma_HD)                      AS So_bill,
           SUM(hd.Tong_tien - hd.So_tien_giam)  AS Doanh_thu
    FROM PTTT pt
    JOIN HOA_DON hd ON hd.Ma_PT = pt.Ma_PT
    WHERE hd.Ma_CN = p_ma_cn
      AND hd.Trang_thai = 'HOAN_TAT'
      AND hd.Ngay_tao >= v_tu AND hd.Ngay_tao < v_den
    GROUP BY pt.Ma_PT, pt.Ten_PT
    HAVING Doanh_thu > 0
       AND (p_doanh_thu_toi_thieu IS NULL OR Doanh_thu >= p_doanh_thu_toi_thieu)
    ORDER BY Doanh_thu DESC, pt.Ten_PT ASC;
END$$

-- Procedure ho tro mo phong POS tren web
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


SET SQL_SAFE_UPDATES = 0;
-- ================= BƯỚC 1: DANH MỤC NỀN =================
INSERT INTO DANH_MUC (Ma_danh_muc, Ten_danh_muc, Mo_ta) VALUES
(1, 'Cà phê', 'Cà phê pha phin và pha máy'),
(2, 'Trà', 'Các loại trà trái cây và trà truyền thống'),
(3, 'Freeze', 'Thức uống đá xay mát lạnh'),
(4, 'Bánh ngọt', 'Bánh ngọt dùng kèm đồ uống'),
(5, 'Món bán chạy', 'Các món được khách chọn nhiều nhất'),
(6, 'Món mới', 'Món mới ra mắt');

INSERT INTO KICH_THUOC (Ma_size, Ten_size) VALUES
(1, 'XS'),
(2, 'S'),
(3, 'M'),
(4, 'L'),
(5, 'XL');

INSERT INTO CHI_NHANH (Ma_CN, Ten_CN, Dia_chi, Trang_thai) VALUES
(1, 'Highlands Coffee Hóc Môn', '27/5A Lý Thường Kiệt, Hóc Môn, TP. Hồ Chí Minh', 'Mở cửa'),
(2, 'Highlands Coffee Nguyễn Huệ', '45 Nguyễn Huệ, Quận 1, TP. Hồ Chí Minh', 'Mở cửa'),
(3, 'Highlands Coffee Bách Khoa', '268 Lý Thường Kiệt, Quận 10, TP. Hồ Chí Minh', 'Mở cửa'),
(4, 'Highlands Coffee Thủ Đức', '1 Võ Văn Ngân, TP. Thủ Đức, TP. Hồ Chí Minh', 'Mở cửa'),
(5, 'Highlands Coffee Gò Vấp', '12 Quang Trung, Gò Vấp, TP. Hồ Chí Minh', 'Bảo trì'),
(6, 'Highlands Coffee Bình Thạnh', '120 Điện Biên Phủ, Bình Thạnh, TP. Hồ Chí Minh', 'Đóng cửa');

INSERT INTO PTTT (Ma_PT, Ten_PT) VALUES
(1, 'Tiền mặt'),
(2, 'MoMo QR'),
(3, 'Payoo Bank Card'),
(4, 'Grab Cashless'),
(5, 'Xanh Cashless'),
(6, 'Be Cashless'),
(7, 'Highlands App PAYOO');

INSERT INTO TOPPING (Ma_topping, Ten_topping, Don_gia) VALUES
(1, 'Shot Espresso', 15000),
(2, 'Trân châu trắng', 7000),
(3, 'Thạch cà phê', 7000),
(4, 'Vải trái', 15000),
(5, 'Kem sữa mặn', 5000),
(6, 'Thạch trà xanh', 7000),
(7, 'Thạch vải', 7000),
(8, 'Thạch đào', 7000),
(9, 'Hạt sen', 15000),
(10, 'Thạch củ năng', 7000),
(11, 'Trân châu dừa', 7000),
(12, 'Trân châu khoai môn', 7000),
(13, 'Trân châu cốm non', 7000),
(14, 'Sữa đặc', 5000),
(15, 'Sữa tươi', 5000),
(16, 'Cafe Việt Nam', 5000);

INSERT INTO KHACH_HANG (Ma_KH, Ho, Ten, SDT, Email, Ngay_tao, Hang_thanh_vien) VALUES
(1, 'Nguyễn', 'Văn An', '0901234561', 'an.nguyen@gmail.com', '2026-01-05 09:12:00', 'DIAMOND'),
(2, 'Trần', 'Thị Bích Ngọc', '0912345672', 'bichngoc.tran@gmail.com', '2026-01-18 14:30:00', 'SILVER'),
(3, 'Lê', 'Hoàng Cường', '0933456783', 'cuong.le@yahoo.com', '2026-02-02 08:45:00', 'SILVER'),
(4, 'Phạm', 'Minh Đức', '0944567894', 'ducpham@outlook.com', '2026-02-20 19:05:00', 'MEMBER'),
(5, 'Hoàng', 'Thị Lan Anh', '0355678905', 'lananh.hoang@gmail.com', '2026-03-03 10:20:00', 'MEMBER'),
(6, 'Huỳnh', 'Quốc Bảo', '0866789016', 'baohuynh95@gmail.com', '2026-03-15 16:40:00', 'SILVER'),
(7, 'Phan', 'Thu Hà', '0977890127', 'thuha.phan@hcmut.edu.vn', '2026-03-28 11:00:00', 'SILVER'),
(8, 'Vũ', 'Đức Thịnh', '0388901238', 'thinh.vu@gmail.com', '2026-04-09 13:15:00', 'MEMBER'),
(9, 'Đặng', 'Ngọc Mai', '0799012349', 'maidang@gmail.com', '2026-04-22 09:50:00', 'SILVER'),
(10, 'Bùi', 'Tuấn Kiệt', '0820123450', 'kiet.bui@gmail.com', '2026-05-06 18:25:00', 'SILVER'),
(11, 'Đỗ', 'Khánh Linh', '0561234561', 'khanhlinh.do@gmail.com', '2026-05-19 15:10:00', 'MEMBER'),
(12, 'Hồ', 'Gia Huy', '0582345672', 'giahuy.ho@yahoo.com', '2026-06-01 07:55:00', 'SILVER'),
(13, 'Ngô', 'Thanh Tâm', '0593456783', 'thanhtam.ngo@gmail.com', '2026-06-14 12:35:00', 'MEMBER'),
(14, 'Dương', 'Hải Yến', '0704567894', 'haiyen.duong@outlook.com', '2026-06-30 17:45:00', 'MEMBER'),
(15, 'Lý', 'Minh Khôi', '0765678905', 'minhkhoi.ly@gmail.com', '2026-07-11 10:05:00', 'MEMBER'),
(16, 'Trương', 'Bảo Châu', '0786789016', 'baochau.truong@gmail.com', '2026-07-25 14:20:00', 'MEMBER'),
(17, 'Đinh', 'Công Phúc', '0897890127', 'congphuc.dinh@gmail.com', '2026-08-08 09:30:00', 'MEMBER'),
(18, 'Mai', 'Thị Hồng Nhung', '0908901238', 'nhung.mai@gmail.com', '2026-08-21 19:40:00', 'MEMBER'),
(19, 'Tô', 'Anh Tuấn', '0919012349', 'anhtuan.to@gmail.com', '2026-09-03 11:25:00', 'MEMBER'),
(20, 'Châu', 'Kim Ngân', '0920123450', 'kimngan.chau@gmail.com', '2026-09-16 16:15:00', 'MEMBER');

INSERT INTO VOUCHER (Ma_Voucher, Ten_Voucher, Diem_doi, Phan_tram_giam, Giam_toi_da, Dieu_kien, Tgian_hieu_luc) VALUES
(1, 'Giảm 5% đơn từ 50K', 10, 5, 10000, 50000, 30),
(2, 'Giảm 10% đơn từ 80K', 20, 10, 20000, 80000, 30),
(3, 'Giảm 10% đơn từ 100K', 25, 10, 30000, 100000, 30),
(4, 'Giảm 15% đơn từ 120K', 30, 15, 30000, 120000, 45),
(5, 'Giảm 20% đơn từ 150K', 40, 20, 40000, 150000, 45),
(6, 'Giảm 25% đơn từ 200K', 60, 25, 60000, 200000, 60),
(7, 'Giảm 30% đơn từ 250K', 80, 30, 80000, 250000, 60),
(8, 'Quà sinh nhật giảm 20%', 50, 20, 50000, 0, 30),
(9, 'Freeze Day giảm 15%', 35, 15, 35000, 90000, 30),
(10, 'Combo bánh và nước giảm 12%', 28, 12, 25000, 99000, 30),
(11, 'Buổi sáng vui vẻ giảm 8%', 15, 8, 15000, 60000, 14),
(12, 'Cuối tuần giảm 10%', 22, 10, 25000, 70000, 14),
(13, 'Giảm 10% đơn từ 40K', 18, 10, 20000, 40000, 30),
(14, 'Giảm 17% đơn từ 300K', 90, 17, 50000, 300000, 90),
(15, 'Khách hàng thân thiết giảm 20%', 100, 20, 70000, 200000, 90),
(16, 'Giảm 3% mọi đơn', 5, 3, 5000, 0, 7),
(17, 'Trà chiều giảm 12%', 24, 12, 22000, 85000, 21),
(18, 'Mừng khai trương giảm 30%', 120, 30, 100000, 300000, 60),
(19, 'Hè rực rỡ giảm 18%', 45, 18, 45000, 130000, 30),
(20, 'Giáng sinh ấm áp giảm 25%', 70, 25, 75000, 180000, 45);

-- ================= BƯỚC 2: SẢN PHẨM =================
INSERT INTO SAN_PHAM (Ma_SP, Ten_SP, Loai_SP, Mo_ta, Trang_thai) VALUES
(1, 'Phin Sữa', 'MON_NUOC', 'Cà phê pha phin truyền thống với sữa đặc', 'Đang bán'),
(2, 'Phin Đen', 'MON_NUOC', 'Cà phê pha phin đậm vị, không sữa', 'Đang bán'),
(3, 'Bạc Xỉu', 'MON_NUOC', 'Nhiều sữa, ít cà phê, vị ngọt béo', 'Đang bán'),
(4, 'Americano', 'MON_NUOC', 'Espresso pha loãng với nước nóng', 'Đang bán'),
(5, 'Cappuccino', 'MON_NUOC', 'Espresso, sữa nóng và lớp bọt sữa dày', 'Đang bán'),
(6, 'Trà Sen Vàng', 'MON_NUOC', 'Trà ô long hương sen, hạt sen và củ năng', 'Đang bán'),
(7, 'Trà Thạch Đào', 'MON_NUOC', 'Trà đào cam sả với thạch đào', 'Đang bán'),
(8, 'Freeze Trà Xanh', 'MON_NUOC', 'Trà xanh xay đá, phủ kem béo', 'Đang bán'),
(9, 'Cookies & Cream Freeze', 'MON_NUOC', 'Bánh quy kem xay đá cùng kem tươi', 'Đang bán'),
(10, 'Classic Phin Freeze', 'MON_NUOC', 'Cà phê phin xay đá, vị đậm đà', 'Hết hàng'),
(11, 'Trà Thạch Vải', 'MON_NUOC', 'Trà vải thanh mát ăn kèm thạch vải', 'Đang bán'),
(12, 'Bánh Tiramisu', 'BANH_NGOT', 'Bánh tiramisu vị cà phê và cacao', 'Đang bán'),
(13, 'Bánh Phô Mai Chanh Dây', 'BANH_NGOT', 'Bánh phô mai phủ sốt chanh dây', 'Đang bán'),
(14, 'Bánh Mousse Cacao', 'BANH_NGOT', 'Bánh mousse cacao mềm mịn', 'Đang bán'),
(15, 'Bánh Su Kem', 'BANH_NGOT', 'Bánh su nhân kem vani', 'Đang bán'),
(16, 'Bánh Mousse Đào', 'BANH_NGOT', 'Bánh mousse vị đào thanh ngọt', 'Đang bán'),
(17, 'Bánh Croissant Bơ', 'BANH_NGOT', 'Bánh sừng bò bơ nướng giòn', 'Đang bán'),
(18, 'Bánh Red Velvet', 'BANH_NGOT', 'Bánh red velvet phủ kem phô mai', 'Ngừng kinh doanh'),
(19, 'Bánh Sữa Chua Phô Mai', 'BANH_NGOT', 'Bánh sữa chua phô mai ngọt ngào', 'Đang bán'),
(20, 'Bánh Matcha Lava', 'BANH_NGOT', 'Bánh Matcha với nhân tan chảy', 'Ngừng kinh doanh'),
(21, 'Bánh Opera Cà Phê', 'BANH_NGOT', 'Bánh nhiều lớp vị cà phê và sô-cô-la đậm đà', 'Ngừng kinh doanh'),
(22, 'Bánh Mì Que Gà Phô Mai', 'BANH_NGOT', 'Bánh mì que nhân gà với phô mai tan chảy', 'Đang bán'),
(23, 'Bánh Mì Que Pate', 'BANH_NGOT', 'Bánh mì que nhân pate với chà bông đậm đà', 'Đang bán');

INSERT INTO MON_NUOC (Ma_SP) VALUES
(1), (2), (3), (4), (5), (6), (7), (8), (9), (10), (11);

INSERT INTO BANH_NGOT (Ma_SP, Don_gia) VALUES
(12, 45000),
(13, 49000),
(14, 49000),
(15, 29000),
(16, 25000),
(17, 35000),
(18, 49000),
(19, 35000),
(20, 45000),
(21, 45000),
(22, 19000),
(23, 19000);

INSERT INTO GIA_SIZE (Ma_SP, Ma_size, Gia_ban) VALUES
(1, 1, 29000), (1, 2, 29000), (1, 3, 39000), (1, 4, 45000),
(2, 1, 29000), (2, 2, 29000), (2, 3, 35000), (2, 4, 39000),
(3, 1, 29000), (3, 2, 29000), (3, 3, 39000), (3, 4, 45000),
(4, 3, 45000), (4, 4, 49000), (4, 5, 55000),
(5, 3, 45000), (5, 4, 49000), (5, 5, 55000),
(6, 3, 45000), (6, 4, 55000), (6, 5, 65000),
(7, 3, 45000), (7, 4, 55000), (7, 5, 65000),
(8, 3, 55000), (8, 4, 65000), (8, 5, 69000),
(9, 3, 55000), (9, 4, 65000), (9, 5, 69000),
(10, 3, 55000), (10, 4, 65000), (10, 5, 69000),
(11, 3, 39000), (11, 4, 45000), (11, 5, 55000);

INSERT INTO SAN_PHAM_THUOC_DANH_MUC (Ma_SP, Ma_danh_muc) VALUES
(1, 1), (2, 1), (3, 1), (4, 1), (5, 1), (10, 1),
(6, 2), (7, 2), (11, 2),
(8, 3), (9, 3), (10, 3),
(12, 4), (13, 4), (14, 4), (15, 4), (16, 4), (17, 4), (18, 4),
(19, 4), (20, 4), (21, 4), (22, 4), (23, 4),
(1, 5), (7, 5), (9, 5), (12, 5), (22, 5), (23, 5),
(13, 6), (8, 6), (19, 6), (20, 6), (21, 6);

INSERT INTO SDT_CN (Ma_CN, SDT) VALUES
(1, '02838910001'),
(1, '02838910002'),
(2, '02838220101'),
(3, '02838650301'),
(4, '02837240401'),
(5, '02839890501'),
(6, '02835140601');

-- ================= BƯỚC 3a: VOUCHER CÁ NHÂN =================
-- Các voucher cấp trực tiếp (quà tặng), không trừ điểm tích lũy.
-- HSD được tính từ Ngay_doi và Tgian_hieu_luc của voucher gốc.
-- Ngày cấp voucher 1 được dời sang 01/11 để còn hạn khi dùng ở hóa đơn 26 (23/11).
-- Giữ voucher 8 hết hạn nhưng chưa quét trạng thái để minh họa function.
INSERT INTO VOUCHER_CA_NHAN (Ma_VCCN, Ngay_doi, HSD, Trang_thai, Ma_Voucher, Ma_KH)
SELECT d.Ma_VCCN, d.Ngay_doi,
       DATE_ADD(d.Ngay_doi, INTERVAL v.Tgian_hieu_luc DAY),
       d.Trang_thai, d.Ma_Voucher, d.Ma_KH
FROM (
    SELECT 1 AS Ma_VCCN, CAST('2026-11-01 09:00:00' AS DATETIME) AS Ngay_doi,
           'CHUA_SU_DUNG' AS Trang_thai, 3 AS Ma_Voucher, 1 AS Ma_KH
    UNION ALL SELECT 2, '2026-11-10 10:00:00', 'CHUA_SU_DUNG', 5, 2
    UNION ALL SELECT 3, '2026-10-15 08:30:00', 'CHUA_SU_DUNG', 2, 3
    UNION ALL SELECT 4, '2026-11-12 14:00:00', 'CHUA_SU_DUNG', 4, 4
    UNION ALL SELECT 5, '2026-11-05 09:00:00', 'CHUA_SU_DUNG', 6, 5
    UNION ALL SELECT 6, '2026-11-05 09:00:00', 'CHUA_SU_DUNG', 7, 5
    UNION ALL SELECT 7, '2026-06-01 09:00:00', 'HET_HAN', 1, 6
    UNION ALL SELECT 8, '2026-08-01 09:00:00', 'CHUA_SU_DUNG', 8, 7
    UNION ALL SELECT 9, '2026-11-18 11:00:00', 'CHUA_SU_DUNG', 12, 8
    UNION ALL SELECT 10, '2026-11-14 09:00:00', 'CHUA_SU_DUNG', 13, 9
    UNION ALL SELECT 11, '2026-11-20 12:00:00', 'CHUA_SU_DUNG', 16, 1
    UNION ALL SELECT 12, '2026-11-15 10:00:00', 'CHUA_SU_DUNG', 9, 10
    UNION ALL SELECT 13, '2026-11-16 15:00:00', 'CHUA_SU_DUNG', 17, 11
    UNION ALL SELECT 14, '2026-11-20 09:00:00', 'CHUA_SU_DUNG', 1, 3
    UNION ALL SELECT 15, '2026-11-21 10:00:00', 'CHUA_SU_DUNG', 20, 12
) AS d
JOIN VOUCHER v ON v.Ma_Voucher = d.Ma_Voucher;

-- ================= BƯỚC 3b: HÓA ĐƠN (header, đều ở GIO_HANG) =================
INSERT INTO HOA_DON (Ma_HD, Ngay_tao, Trang_thai, Ma_CN, Ma_KH) VALUES
(1, '2026-09-12 10:05:00', 'GIO_HANG', 2, 1),
(2, '2026-09-15 14:30:00', 'GIO_HANG', 2, 2),
(3, '2026-09-20 09:10:00', 'GIO_HANG', 1, 4),
(4, '2026-09-28 16:40:00', 'GIO_HANG', 3, 1),
(5, '2026-10-02 08:25:00', 'GIO_HANG', 2, 5),
(6, '2026-10-05 19:00:00', 'GIO_HANG', 4, 6),
(7, '2026-10-10 09:15:00', 'GIO_HANG', 1, 1),
(8, '2026-10-12 12:40:00', 'GIO_HANG', 3, 7),
(9, '2026-10-18 17:20:00', 'GIO_HANG', 1, 8),
(10, '2026-10-24 15:20:00', 'GIO_HANG', 1, 1),
(11, '2026-10-30 18:10:00', 'GIO_HANG', 3, 3),
(12, '2026-11-02 07:40:00', 'GIO_HANG', 2, 9),
(13, '2026-11-05 20:05:00', 'GIO_HANG', 4, 11),
(14, '2026-11-08 08:55:00', 'GIO_HANG', 2, 1),
(15, '2026-11-12 13:15:00', 'GIO_HANG', 1, 12),
(16, '2026-11-15 10:30:00', 'GIO_HANG', 3, 13),
(17, '2026-11-17 16:50:00', 'GIO_HANG', 2, 16),
(18, '2026-11-19 09:35:00', 'GIO_HANG', 4, 19),
(19, '2026-11-20 11:05:00', 'GIO_HANG', 1, 17),
(20, '2026-11-21 15:45:00', 'GIO_HANG', 3, 10),
(21, '2026-11-22 07:15:00', 'GIO_HANG', 1, 4),
(22, '2026-11-22 10:20:00', 'GIO_HANG', 1, 15),
(23, '2026-11-22 16:10:00', 'GIO_HANG', 1, 12),
(24, '2026-11-23 06:35:00', 'GIO_HANG', 1, 3),
(25, '2026-11-23 07:10:00', 'GIO_HANG', 1, 7),
(26, '2026-11-23 07:45:00', 'GIO_HANG', 1, 1),
(27, '2026-11-23 08:30:00', 'GIO_HANG', 1, 9),
(28, '2026-11-23 09:50:00', 'GIO_HANG', 1, 12),
(29, '2026-11-23 10:15:00', 'GIO_HANG', 1, 13),
(30, '2026-11-23 11:00:00', 'GIO_HANG', 2, 11),
(31, '2026-11-23 11:20:00', 'GIO_HANG', 1, 15),
(32, '2026-11-23 13:05:00', 'GIO_HANG', 1, 2),
(33, '2026-11-23 14:25:00', 'GIO_HANG', 1, 10),
(34, '2026-11-23 15:10:00', 'GIO_HANG', 1, 3),
(35, '2026-11-23 16:00:00', 'GIO_HANG', 1, 1),
(36, '2026-11-23 17:30:00', 'GIO_HANG', 1, 18),
(37, '2026-11-23 18:45:00', 'GIO_HANG', 1, 6),
(38, '2026-11-23 19:40:00', 'GIO_HANG', 1, 14),
(39, '2026-11-23 20:10:00', 'GIO_HANG', 3, 4),
(40, '2026-11-23 21:15:00', 'GIO_HANG', 1, 20),
(41, '2026-11-24 08:20:00', 'GIO_HANG', 1, 8),
(42, '2026-11-24 08:30:00', 'GIO_HANG', 3, 14),
(43, '2026-11-24 08:45:00', 'GIO_HANG', 1, 2),
(44, '2026-11-24 08:55:00', 'GIO_HANG', 2, 6),
(45, '2026-11-24 09:05:00', 'GIO_HANG', 2, 5),
(46, '2026-11-24 09:15:00', 'GIO_HANG', 1, 7),
(47, '2026-11-24 09:25:00', 'GIO_HANG', 2, 11),
(48, '2026-11-24 09:35:00', 'GIO_HANG', 3, 15),
(49, '2026-11-24 09:45:00', 'GIO_HANG', 4, 16),
(50, '2026-11-24 09:55:00', 'GIO_HANG', 1, 18),
(51, '2026-11-24 10:05:00', 'GIO_HANG', 2, 19);

-- ================= BƯỚC 3c: CHI TIẾT HÓA ĐƠN =================
-- (a) Chỉ dùng các sản phẩm có trạng thái 'Đang bán' (loại bỏ 10, 18, 20, 21)
INSERT INTO CHI_TIET_HOA_DON (Ma_HD, Ma_chi_tiet, Ma_SP, Ma_size, Dang_mon, So_luong, Don_gia, Thanh_tien, Ghi_chu) VALUES
(1, 1, 1, 3, 'Đá', 2, 0, 0, NULL),
(1, 2, 12, NULL, NULL, 1, 0, 0, NULL),
(2, 1, 8, 4, 'Đá', 1, 0, 0, NULL),
(2, 2, 14, NULL, NULL, 1, 0, 0, NULL),
(3, 1, 2, 2, 'Nóng', 1, 0, 0, NULL),
(3, 2, 3, 3, 'Đá', 1, 0, 0, NULL),
(3, 3, 16, NULL, NULL, 2, 0, 0, NULL),
(4, 1, 1, 4, 'Đá', 1, 0, 0, NULL),
(5, 1, 5, 3, 'Nóng', 2, 0, 0, NULL),
(5, 2, 17, NULL, NULL, 2, 0, 0, NULL),
(6, 1, 9, 5, 'Đá', 1, 0, 0, NULL),
(6, 2, 9, 4, 'Đá', 1, 0, 0, NULL),
(7, 1, 1, 3, 'Nóng', 1, 0, 0, NULL),
(7, 2, 16, NULL, NULL, 2, 0, 0, NULL),
(8, 1, 7, 4, 'Đá', 2, 0, 0, NULL),
(8, 2, 13, NULL, NULL, 1, 0, 0, NULL),
(9, 1, 4, 3, 'Nóng', 1, 0, 0, NULL),
(9, 2, 15, NULL, NULL, 2, 0, 0, NULL),
(10, 1, 6, 3, 'Đá', 1, 0, 0, NULL),
(10, 2, 12, NULL, NULL, 1, 0, 0, NULL),
(11, 1, 8, 4, 'Đá', 2, 0, 0, NULL),
(11, 2, 13, NULL, NULL, 1, 0, 0, NULL),
(12, 1, 1, 2, 'Đá', 2, 0, 0, NULL),
(12, 2, 17, NULL, NULL, 1, 0, 0, NULL),
(13, 1, 9, 5, 'Đá', 1, 0, 0, NULL),
(14, 1, 1, 3, 'Đá', 1, 0, 0, NULL),
(14, 2, 17, NULL, NULL, 1, 0, 0, NULL),
(15, 1, 7, 3, 'Đá', 1, 0, 0, NULL),
(15, 2, 6, 3, 'Đá', 1, 0, 0, NULL),
(15, 3, 14, NULL, NULL, 1, 0, 0, NULL),
(16, 1, 3, 4, 'Đá', 2, 0, 0, NULL),
(16, 2, 12, NULL, NULL, 1, 0, 0, NULL),
(17, 1, 5, 4, 'Nóng', 1, 0, 0, NULL),
(17, 2, 2, 4, 'Nóng', 1, 0, 0, NULL),
(18, 1, 1, 3, 'Đá', 1, 0, 0, NULL),
(18, 2, 17, NULL, NULL, 1, 0, 0, NULL),
(19, 1, 9, 4, 'Đá', 1, 0, 0, NULL),
(20, 1, 8, 3, 'Đá', 1, 0, 0, NULL),
(20, 2, 13, NULL, NULL, 1, 0, 0, NULL),
(21, 1, 2, 3, 'Nóng', 1, 0, 0, NULL),
(22, 1, 1, 4, 'Đá', 1, 0, 0, NULL),
(23, 1, 9, 3, 'Đá', 1, 0, 0, NULL),
(23, 2, 16, NULL, NULL, 1, 0, 0, NULL),
(24, 1, 2, 3, 'Nóng', 1, 0, 0, NULL),
(24, 2, 17, NULL, NULL, 1, 0, 0, NULL),
(25, 1, 3, 3, 'Đá', 2, 0, 0, 'Ít đá'),
(26, 1, 1, 4, 'Đá', 1, 0, 0, NULL),
(26, 2, 12, NULL, NULL, 1, 0, 0, NULL),
(27, 1, 4, 3, 'Nóng', 1, 0, 0, NULL),
(27, 2, 5, 4, 'Nóng', 1, 0, 0, NULL),
(28, 1, 6, 4, 'Đá', 2, 0, 0, NULL),
(29, 1, 4, 4, 'Đá', 1, 0, 0, NULL),
(29, 2, 12, NULL, NULL, 1, 0, 0, NULL),
(30, 1, 1, 3, 'Nóng', 1, 0, 0, NULL),
(30, 2, 15, NULL, NULL, 1, 0, 0, NULL),
(31, 1, 1, 3, 'Đá', 3, 0, 0, NULL),
(32, 1, 8, 4, 'Đá', 1, 0, 0, NULL),
(32, 2, 14, NULL, NULL, 1, 0, 0, NULL),
(33, 1, 9, 5, 'Đá', 1, 0, 0, NULL),
(33, 2, 13, NULL, NULL, 1, 0, 0, NULL),
(34, 1, 7, 4, 'Đá', 2, 0, 0, NULL),
(35, 1, 11, 4, 'Đá', 1, 0, 0, NULL),
(35, 2, 15, NULL, NULL, 2, 0, 0, NULL),
(36, 1, 2, 2, 'Nóng', 1, 0, 0, NULL),
(36, 2, 16, NULL, NULL, 1, 0, 0, NULL),
(37, 1, 5, 3, 'Nóng', 2, 0, 0, NULL),
(37, 2, 1, 2, 'Đá', 1, 0, 0, NULL),
(38, 1, 8, 3, 'Đá', 2, 0, 0, NULL),
(40, 1, 3, 2, 'Đá', 1, 0, 0, NULL),
(40, 2, 1, 2, 'Nóng', 1, 0, 0, NULL),
-- Các hóa đơn bổ sung dùng đầy đủ sản phẩm mới đang bán (19, 22, 23) và đồ uống đi kèm topping (7 -> 16)
(46, 1, 11, 3, 'Đá', 1, 0, 0, NULL),
(46, 2, 19, NULL, NULL, 1, 0, 0, NULL),
(46, 3, 22, NULL, NULL, 2, 0, 0, 'Nướng giòn'),
(47, 1, 7, 3, 'Đá', 1, 0, 0, NULL),
(47, 2, 22, NULL, NULL, 1, 0, 0, NULL),
(47, 3, 23, NULL, NULL, 2, 0, 0, NULL),
(48, 1, 6, 4, 'Đá', 2, 0, 0, NULL),
(48, 2, 23, NULL, NULL, 1, 0, 0, NULL),
(49, 1, 8, 4, 'Đá', 1, 0, 0, NULL),
(49, 2, 22, NULL, NULL, 1, 0, 0, NULL),
(49, 3, 23, NULL, NULL, 1, 0, 0, NULL),
(50, 1, 1, 3, 'Đá', 2, 0, 0, NULL),
(50, 2, 19, NULL, NULL, 1, 0, 0, NULL),
(51, 1, 3, 4, 'Đá', 1, 0, 0, NULL),
(51, 2, 19, NULL, NULL, 1, 0, 0, NULL);

-- (b) Các đơn tình huống demo: thêm món qua SP_ThemMon
-- Hóa đơn 39 (x02)
CALL SP_ThemMon(39, 4, 9, 4, 'Đá', 2, NULL);
CALL SP_ThemMon(39, 4, 13, NULL, NULL, 1, NULL);
-- Hóa đơn 41 (s_cart)
CALL SP_ThemMon(41, 8, 3, 3, 'Đá', 1, 'Ít ngọt');
CALL SP_ThemMon(41, 8, 12, NULL, NULL, 1, NULL);
-- Hóa đơn 42 (s_chopos2)
CALL SP_ThemMon(42, 14, 7, 3, 'Nóng', 1, 'Ít đường');
-- Hóa đơn 43 (s_chopos)
CALL SP_ThemMon(43, 2, 8, 4, 'Đá', 2, NULL);
CALL SP_ThemMon(43, 2, 14, NULL, NULL, 1, NULL);
-- Hóa đơn 44 (s_chuanbi): đổi từ món 10 (Hết hàng) sang món 9 (Đang bán)
CALL SP_ThemMon(44, 6, 9, 4, 'Đá', 1, NULL);
CALL SP_ThemMon(44, 6, 17, NULL, NULL, 1, NULL);
-- Hóa đơn 45 (s_cart_vc)
CALL SP_ThemMon(45, 5, 5, 4, 'Nóng', 1, NULL);
CALL SP_ThemMon(45, 5, 9, 5, 'Đá', 1, NULL);
CALL SP_ThemMon(45, 5, 12, NULL, NULL, 1, NULL);
CALL SP_ThemMon(45, 5, 15, NULL, NULL, 1, NULL);

-- ================= BƯỚC 3d: TOPPING (phủ đủ từ 1 đến 16) =================
INSERT INTO CHON_TOPPING (Ma_HD, Ma_chi_tiet, Ma_topping, Don_gia, So_luong) VALUES
(2, 1, 2, 7000, 1),
(4, 1, 3, 7000, 1),
(6, 1, 5, 5000, 1),
(8, 1, 6, 7000, 1),
(13, 1, 1, 15000, 1),
(13, 1, 4, 15000, 1),
(14, 1, 2, 7000, 1),
(20, 1, 5, 5000, 1),
(26, 1, 1, 15000, 1),
(28, 1, 2, 7000, 1),
(34, 1, 6, 7000, 1),
(38, 1, 5, 5000, 1),
(41, 1, 2, 7000, 1),
(43, 1, 2, 7000, 1),
(45, 2, 5, 5000, 1),
-- Bổ sung đầy đủ topping mới từ 7 đến 16 cho các đơn 46 -> 51
(46, 1, 7, 7000, 1),   -- Thạch vải
(46, 1, 11, 7000, 1),  -- Trân châu dừa
(47, 1, 8, 7000, 1),   -- Thạch đào
(47, 1, 12, 7000, 1),  -- Trân châu khoai môn
(48, 1, 9, 15000, 1),  -- Hạt sen
(48, 1, 10, 7000, 1),  -- Thạch củ năng
(49, 1, 13, 7000, 1),  -- Trân châu cốm non
(50, 1, 14, 5000, 1),  -- Sữa đặc
(50, 1, 16, 5000, 1),  -- Cafe Việt Nam
(51, 1, 15, 5000, 1);  -- Sữa tươi

-- ================= BƯỚC 4: GẮN VOUCHER =================
UPDATE HOA_DON SET Ma_VCCN = 3 WHERE Ma_HD = 11;
UPDATE HOA_DON SET Ma_VCCN = 1 WHERE Ma_HD = 26;
UPDATE HOA_DON SET Ma_VCCN = 12 WHERE Ma_HD = 33;
UPDATE HOA_DON SET Ma_VCCN = 4 WHERE Ma_HD = 39;
UPDATE HOA_DON SET Ma_VCCN = 2 WHERE Ma_HD = 43;

-- ================= BƯỚC 5: ĐỔI TRẠNG THÁI =================
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 1;
UPDATE HOA_DON SET Ma_PT = 5, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 2;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 3;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 4;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 5;
UPDATE HOA_DON SET Ma_PT = 4, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 6;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 7;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 8;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 9;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 10;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 11;
UPDATE HOA_DON SET Trang_thai = 'DANG_CHUAN_BI' WHERE Ma_HD = 11;
UPDATE HOA_DON SET Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 11;
UPDATE HOA_DON SET Ma_PT = 6, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 12;
UPDATE HOA_DON SET Ma_PT = 7, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 13;
UPDATE HOA_DON SET Ma_PT = 7, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 14;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 15;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 16;
UPDATE HOA_DON SET Ma_PT = 5, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 17;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 18;
UPDATE HOA_DON SET Ma_PT = 4, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 19;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 20;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 21;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 22;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 23;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 24;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 25;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 26;
UPDATE HOA_DON SET Trang_thai = 'DANG_CHUAN_BI' WHERE Ma_HD = 26;
UPDATE HOA_DON SET Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 26;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 27;
UPDATE HOA_DON SET Ma_PT = 4, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 28;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 29;
UPDATE HOA_DON SET Trang_thai = 'DA_HUY' WHERE Ma_HD = 29;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 30;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 31;
UPDATE HOA_DON SET Ma_PT = 5, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 32;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 33;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 34;
UPDATE HOA_DON SET Ma_PT = 7, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 35;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 36;
UPDATE HOA_DON SET Ma_PT = 6, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 37;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 38;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 39;
UPDATE HOA_DON SET Trang_thai = 'DA_HUY' WHERE Ma_HD = 39;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 40;
-- hóa đơn 41 (s_cart): giữ ở GIO_HANG để demo thêm/sửa/xóa món
UPDATE HOA_DON SET Ma_PT = 5, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 42;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 43;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'CHO_POS_XAC_NHAN' WHERE Ma_HD = 44;
UPDATE HOA_DON SET Trang_thai = 'DANG_CHUAN_BI' WHERE Ma_HD = 44;
-- hóa đơn 45 (s_cart_vc): giữ ở GIO_HANG để demo thêm/sửa/xóa món
-- Các hóa đơn mới 46 -> 51 chốt hoàn tất
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 46;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 47;
UPDATE HOA_DON SET Ma_PT = 3, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 48;
UPDATE HOA_DON SET Ma_PT = 4, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 49;
UPDATE HOA_DON SET Ma_PT = 1, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 50;
UPDATE HOA_DON SET Ma_PT = 2, Trang_thai = 'HOAN_TAT' WHERE Ma_HD = 51;

-- Lịch sử điểm do trigger ghi bằng giờ chạy seed; chỉnh Thoi_gian về sau giờ tạo đơn 20 phút cho giống thực tế
UPDATE LICH_SU_DIEM ls JOIN HOA_DON hd ON ls.Ma_HD = hd.Ma_HD
   SET ls.Thoi_gian = DATE_ADD(hd.Ngay_tao, INTERVAL 20 MINUTE);

-- ================= BƯỚC 6: ĐỔI ĐIỂM LẤY VOUCHER =================
CALL SP_DoiVoucher(1, 2);   -- KH 1 đổi voucher 2 (20 điểm)
CALL SP_DoiVoucher(3, 11);  -- KH 3 đổi voucher 11 (15 điểm)

SET SQL_SAFE_UPDATES = 1;