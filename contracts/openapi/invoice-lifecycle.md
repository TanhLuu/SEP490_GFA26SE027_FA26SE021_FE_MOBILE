# Hóa đơn và phiên thanh toán

Membership purchase rejects an effective amount outside whole VND 1,000..50,000,000 with
422 `PACKAGE_PAYMENT_AMOUNT_UNSUPPORTED` before persisting the purchase. Promotion discounts
are included in that validation. Catalog decimal precision remains unchanged.

Billing reuses the invoice's open checkout across request IDs and returns its original
`clientRequestId` and `payUrl`. Persist the returned request ID. Intent views add nullable
`providerStatus` and `providerAmountPaid`; these observations do not replace the invoice ledger.
After a backend-confirmed FAILED/CANCELLED/EXPIRED attempt with no collected funds, clear the
stored reference to allow a new attempt. Preserve it on transport errors and while money needs reconciliation.

- `DRAFT`: bản nháp, chưa nhận thanh toán.
- `ISSUED`: đã phát hành, chờ thanh toán.
- `PAID`: Billing đã xác minh đủ tiền; service nghiệp vụ xử lý kích hoạt.
- `VOID`: đã hủy khi chưa thu tiền, không nhận thanh toán mới.

Không còn trạng thái hóa đơn quá hạn, API đánh dấu quá hạn hoặc worker nhắc công nợ. `dueAt` là hạn thanh toán, được gửi sang PayOS. Worker kiểm tra PayOS và chỉ hủy hóa đơn hết hạn khi xác nhận chưa nhận tiền.

Phiên thanh toán có trạng thái riêng: `CREATED`, `PENDING`, `SUCCEEDED`, `FAILED`, `CANCELLED`, `EXPIRED`. Phiên hết hạn/thất bại không đồng nghĩa hóa đơn đã hủy hoặc đã thanh toán. Web không tự suy diễn thanh toán thành công từ redirect hoặc ngày giờ.

AA chỉ đọc hóa đơn trong tenant của mình. AA được phát hành bản nháp và hủy hóa đơn chưa thu tiền thuộc khoản thu của hiệp hội; không tự sửa trạng thái đã thanh toán hay quản trị hóa đơn phí nền tảng. Các thao tác tiếp tục kiểm tra phiên bản và khóa giao dịch trên BE.

Migration `20261015233018_RetireInvoiceOverdueAndReminders` xóa bảng `PaymentReminder` và cập nhật ba CHECK constraint. Migration dừng nếu có lịch sử quá hạn hoặc nhắc việc chưa hủy, để dữ liệu cũ được xem xét trước. Giữ nguyên migration lịch sử; rollback schema không phục hồi các nhắc việc đã xóa.

Thanh toán toàn bộ: không chia khoản thu thành nhiều lần. Mỗi phiên mới yêu cầu đúng tổng hóa đơn chưa thu tiền. Tiền PayOS thực nhận chưa đủ được giữ ở providerAmountPaid để đối soát; hóa đơn vẫn ISSUED, không ghi nhận giao dịch thành công hoặc kích hoạt quyền lợi. DRAFT chỉ là bước lập hóa đơn nội bộ; ba luồng mua gói/sự kiện tự phát hành ngay trong cùng transaction.

Biên nhận được Backend tự phát hành sau khi xác minh thanh toán đủ; không còn API/nút phát hành thủ công. Xem [hợp đồng biên nhận tự động](automatic-receipts.md).
