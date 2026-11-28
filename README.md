# Highlands Coffee – Assignment 2

Ứng dụng Next.js + NestJS kết nối **MySQL 8.4**, database **Highland_coffee** theo `database/demo.sql`.

## Chạy dự án

```powershell
npm run setup
npm run db:up
# Chỉ chạy khi Highland_coffee chưa có bảng:
npm run db:import-demo
npm run dev
```

Truy cập http://localhost:3000. Backend: http://127.0.0.1:3001/api/health.
Database đã được nhập trên máy này; không cần nhập lại.

MySQL Docker dùng **127.0.0.1:3307** vì cổng 3306 đang có dịch vụ MySQL84 trên Windows. Trong Workbench, chọn Standard TCP/IP, host 127.0.0.1, port 3307, username root, mật khẩu MYSQL_ROOT_PASSWORD trong `.env`, schema Highland_coffee. Tài khoản ứng dụng là DB_USER/DB_PASSWORD trong `.env`, chỉ được đọc và gọi các routine cần thiết.

```powershell
node scripts/docker.mjs compose exec mysql mysql -u root -p
```

```sql
USE Highland_coffee;
SHOW TABLES;
SELECT * FROM CHI_TIET_HOA_DON;
```

## Các màn hình

- Thực đơn: tra cứu 23 sản phẩm, lọc danh mục, trạng thái, loại, khoảng giá, sắp xếp. Mã số tự tăng; kích thước lấy từ GIA_SIZE.
- Hóa đơn & giỏ hàng: chọn đơn, tìm/sắp xếp món; thêm/sửa/xóa bằng SP_ThemMon, SP_SuaMon, SP_XoaMon. Danh sách lấy từ SP_XemChiTietGioHang. Chỉ đơn GIO_HANG được sửa; seed có đơn 41 và 45. Với món nước cần chọn size và Đá/Nóng; bánh không có size.
- Điểm & voucher: xem lịch sử, gọi SP_DoiVoucher với 2 tham số; mã voucher cá nhân do MySQL tự sinh.
- Báo cáo: SP_ThongKeMonDaMua theo khách hàng, khoảng ngày, số lượng tối thiểu; FN_DemVoucherKhaDung và FN_TongChiTieuKhachHang hiển thị số voucher còn hạn và chi tiêu toàn bộ lịch sử.

## SQL và lưu trữ

- `database/demo.sql`: bản nguyên gốc file được cung cấp.
- `database/app-support.sql`: bản sửa hai hàm cursor bị trùng tên biến/cột và thủ tục chuyển trạng thái phục vụ ứng dụng. Chạy sau demo.sql.
- `npm run db:update`: cập nhật riêng SQL bổ sung và cấp quyền, không nạp lại seed.
- `docs/DOI_CHIEU_DEMO_BTL2.md`: đối chiếu đề, API, những điểm cần lưu ý.
- `docs/archive/before-demo/`: code và script trước khi thay đổi.
- `docs/archive/legacy-sql/`: database cũ để tham khảo, không chạy vào database mới.
- `docs/archive/private-backups/`: dữ liệu/schema/routine/trigger cũ và cấu hình riêng, được loại khỏi Git.

Database cũ HighlandsCoffeeDB vẫn được giữ nguyên trong cùng Docker volume. Script import từ chối ghi đè nếu Highland_coffee đã có bảng. Sau lỗi nhập, cần kiểm tra schema đang nhập dở; không tự chạy lại hoặc xóa dữ liệu.

## Kiểm thử

```powershell
npm run build
npm test
npm run db:check
npm run test:db:fresh
npm run test:integration
```

`db:check` chỉ đọc database hiện tại. Hai bài kiểm thử sau tạo database riêng có tên Highland_demo_test_..., rồi dọn database đó. Kiểm thử API chạy backend tạm trên cổng 3101. Các script kiểm thử nằm trong docs/testing.
