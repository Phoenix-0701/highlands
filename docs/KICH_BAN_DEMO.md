# Kịch bản kiểm thử (có thay đổi dữ liệu)

Backup trước. Mọi thao tác trên web ghi vào database thật. Không dùng đơn hoàn tất để test CRUD. Có thể dùng khách #8 giỏ #41 nếu vẫn tồn tại và ở GIO_HANG; nếu không, chọn khách khác hoặc để web tạo giỏ mới.

| Test | Thao tác | Kết quả mong đợi | Đối chiếu SQL |
|---|---|---|---|
| 1 | Đổi khách | Giỏ, đơn, điểm và voucher không lẫn | SELECT HOA_DON WHERE Ma_KH=... |
| 2 | Khách chưa có giỏ: thêm bánh | Tạo 1 header + 1 chi tiết, không size/topping | SELECT HOA_DON, CHI_TIET_HOA_DON |
| 3 | Thêm nước size hợp lệ, Đá/Nóng, 2 ly, topping | Cùng Ma_HD, có CHON_TOPPING, tổng tiền theo trigger | CALL SP_XemChiTietGioHang(...); SELECT CHON_TOPPING |
| 4 | Sửa số lượng/ghi chú | SP_SuaMon, tổng mới; tìm/sắp xếp chi tiết | CALL SP_XemChiTietGioHang(...) |
| 5 | Xóa món đã thêm | SP_XoaMon, tổng giảm, topping xóa cascade | SELECT CHI_TIET_HOA_DON, CHON_TOPPING |
| 6 | Chọn/bỏ voucher còn hạn | Hiện 2 result set, tiền giảm từ DB | CALL SP_XemVoucherCoTheDung(...); SELECT HOA_DON |
| 7 | Chọn PTTT, gửi hoặc hoàn tất trực tiếp | Không sửa giỏ nữa, không quay GIO_HANG | SELECT HOA_DON |
| 8 | HOAN_TAT | Điểm nhận = floor(thực trả/10000), lịch sử 1 dòng nếu >0, voucher dùng | SELECT KHACH_HANG, LICH_SU_DIEM, VOUCHER_CA_NHAN |
| 9 | Hủy đơn khác đang dùng voucher | DA_HUY, Ma_VCCN NULL, voucher được giải phóng | SELECT HOA_DON, VOUCHER_CA_NHAN |
| 10 | Đổi voucher bằng điểm nếu đủ | SP_DoiVoucher trừ điểm và tạo lịch sử âm | SELECT KHACH_HANG, VOUCHER_CA_NHAN, LICH_SU_DIEM |
| 11 | Tài khoản, thống kê theo ngày và SL | Hai function khớp SQL, procedure thống kê lọc đúng | SELECT FN_*; CALL SP_ThongKeMonDaMua(...) |

Mục 3.1: thêm từ Thực đơn; sửa/xóa trực tiếp ở Hóa đơn bằng 3 procedure CRUD. Mục 3.2: Hóa đơn gọi SP_XemChiTietGioHang theo khách và mã đơn được chọn, có tìm/sắp xếp, validate và thông báo lỗi. Mục 3.3: Tài khoản gọi SP_ThongKeMonDaMua với input WHERE/HAVING, đồng thời hiển thị hai function. Voucher là bổ sung, không thay thế phần thống kê đã chọn.

Kiểm tra lỗi thêm: số lượng 0, dùng voucher không thuộc khách/không đủ điều kiện, gửi đơn rỗng, gửi chưa chọn thanh toán, sửa đơn đã gửi; UI/backend/SQL phải từ chối. Dùng API để thử các input sai mà UI đã chặn. Không thử trên dữ liệu quan trọng.
