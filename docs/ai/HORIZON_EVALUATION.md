# Sai số dự báo theo độ dài dự báo

> Tệp này do `python -m data_prep.s10_horizon_evaluation` sinh ra. Chạy lại để cập nhật.

Dự báo đệ quy từ 4 điểm xuất phát (cách nhau 10 ngày, từ 2017-11-01 đến 2017-12-01) trên 500 chuỗi. Data is external (D:\FH4\repo\data\train.csv); results are measured on that dataset, not on this system's own sales history.

Mỗi hàng là một độ dài dự báo. **WAPE cửa sổ**: sai số trên các ngày 1 đến h. **WAPE ngày h**: sai số riêng của ngày thứ h. **WAPE tổng cầu**: lệch giữa tổng cầu dự báo và thực tế trong h ngày (số mà đề xuất đặt hàng dùng). **Lệch**: dự báo cao (+) hay thấp (-) hơn thực tế.

## seasonal_naive_7d

| Độ dài | WAPE cửa sổ | MAE cửa sổ | WAPE ngày h | WAPE tổng cầu | Lệch |
|---:|---:|---:|---:|---:|---:|
| 1 ngày | 20.0% | 12.09 | 20.0% | 20.0% | 6.7% |
| 7 ngày | 18.9% | 10.91 | 14.6% | 11.8% | 4.8% |
| 14 ngày | 21.0% | 11.74 | 20.1% | 13.1% | 7.9% |
| 30 ngày | 25.5% | 13.48 | 38.3% | 18.3% | 14.8% |

## weekday_mean

| Độ dài | WAPE cửa sổ | MAE cửa sổ | WAPE ngày h | WAPE tổng cầu | Lệch |
|---:|---:|---:|---:|---:|---:|
| 1 ngày | 17.7% | 10.71 | 17.7% | 17.7% | -8.6% |
| 7 ngày | 17.8% | 10.27 | 17.7% | 16.5% | -9.4% |
| 14 ngày | 17.9% | 10.03 | 18.2% | 13.9% | -6.7% |
| 30 ngày | 18.3% | 9.67 | 19.2% | 10.9% | -0.9% |

## random_forest_engineered

| Độ dài | WAPE cửa sổ | MAE cửa sổ | WAPE ngày h | WAPE tổng cầu | Lệch |
|---:|---:|---:|---:|---:|---:|
| 1 ngày | 12.4% | 7.49 | 12.4% | 12.4% | -0.4% |
| 7 ngày | 12.1% | 6.99 | 11.4% | 7.0% | -1.3% |
| 14 ngày | 12.9% | 7.21 | 13.3% | 6.6% | 0.1% |
| 30 ngày | 13.9% | 7.34 | 16.1% | 7.0% | 2.3% |

## So với baseline tốt nhất (WAPE cửa sổ)

| Độ dài | Baseline tốt nhất | Mô hình | WAPE baseline | WAPE mô hình | Giảm sai số |
|---:|---|---|---:|---:|---:|
| 1 ngày | weekday_mean | random_forest_engineered | 17.7% | 12.4% | 30.1% |
| 7 ngày | weekday_mean | random_forest_engineered | 17.8% | 12.1% | 31.9% |
| 14 ngày | weekday_mean | random_forest_engineered | 17.9% | 12.9% | 28.2% |
| 30 ngày | weekday_mean | random_forest_engineered | 18.3% | 13.9% | 24.2% |

## Cách đọc

1. Sai số có thể tăng theo độ dài dự báo do dự báo đệ quy tích lũy sai số; không nhất thiết tăng đơn điệu. Các giá trị một ngày trong MODEL_EVALUATION_KAGGLE.md dùng lịch đánh giá khác, không phải kết quả 30 ngày.
2. Sai số tổng cầu thường nhỏ hơn sai số từng ngày vì sai số ngược dấu của các ngày triệt tiêu nhau. Đề xuất đặt hàng dựa trên tổng cầu trong thời gian giao hàng nên chịu ảnh hưởng của cột này nhiều hơn.
3. Nếu cột Lệch luôn âm, mô hình dự báo thấp hơn thực tế và dễ gây thiếu hàng; nếu luôn dương thì dễ gây tồn nhiều. Đây là lý do đề xuất đặt hàng có tồn kho an toàn.
4. Kết quả đo trên dữ liệu ghi ở đầu tệp. Với dữ liệu bán hàng thật của doanh nghiệp cần chạy lại.

## Thông tin tái lập lượt nộp

Ngày tính: 05/12/2026; revision 21de099. Lệnh: `python -X utf8 -m data_prep.s10_horizon_evaluation --origin-step 10`. Random Forest: 100 cây, max_depth=12, min_samples_split=4, random_state=42; train đầy đủ theo tệp train.csv hiện có. Dữ liệu test 60 ngày, 500 chuỗi; bốn mốc chồng lấn nên không được coi là bốn mẫu độc lập. Kết quả đánh giá pipeline offline, không thay model triển khai.

Lượt tính đã ghi JSON và Markdown lúc 23:39:03; sau đó lệnh thoát mã 1 vì console Windows cp1252 không in được tiếng Việt. Lỗi xảy ra ở print sau khi đã lưu hai tệp, không ở bước tính metric. JSON đã được đọc lại, kiểm tra đủ horizon và số dòng đánh giá. Không chạy lại huấn luyện chỉ để in lại console.
