/*******************************************************************************
  PROYEK ANALISIS DATA E-COMMERCE (OLIST BRAZIL)
  Platform: PostgreSQL
  Oleh: Ahmad Musthofanur
*******************************************************************************/

--------------------------------------------------------------------------------
-- DATA EXPLORATION (Statistika Deskriptif)
--------------------------------------------------------------------------------
-- 1. Berapa total pesanan (orders) yang tercatat dalam seluruh periode dataset?
SELECT COUNT(order_id) AS total_order
FROM orders;
-- 2. Berapa jumlah pelanggan (unique customers) yang berasal dari masing-masing negara bagian (customer_state)?
SELECT
	customer_state,
	COUNT(DISTINCT customer_unique_id) AS total_unique_customers
FROM customers
GROUP BY 1
ORDER BY 2 DESC
-- 3. Berapa rata-rata, nilai minimum, dan nilai maksimum dari biaya ongkos kirim (freight_value)?
SELECT
	ROUND(AVG(freight_value), 2) AS rata_rata_ongkir,
	MIN(freight_value) AS nilai_minimal_ongkir,
	MAX(freight_value) AS nilai_maksimum_ongkir
FROM order_items;
-- 4. Tampilkan daftar 10 kategori produk yang paling banyak memiliki variasi produk (product_id unik).
SELECT
	product_category_name,
	COUNT(DISTINCT product_id) AS product_unik
FROM products
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;
-- 5. Berapa banyak pesanan yang statusnya 'canceled' (dibatalkan) dan berapa persentasenya terhadap total pesanan?
SELECT
    COUNT(*) FILTER (WHERE order_status = 'canceled') AS total_dibatalkan,
    ROUND(100 * COUNT(*) FILTER (WHERE order_status = 'canceled')::numeric / COUNT(*),2) AS persentase_dibatalkan
FROM orders;
--------------------------------------------------------------------------------
-- BUSINESS PERFORMANCE (Revenue & Product Analysis)
--------------------------------------------------------------------------------

-- 6. Tampilkan 10 kategori produk dengan total pendapatan (revenue) tertinggi.
SELECT
	p.product_category_name AS kategori_produk,
	SUM(oi.price) AS revenue
FROM products p
JOIN order_items oi
	ON oi.product_id = p.product_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;
-- 7. Hitung rata-rata skor ulasan (review_score) untuk setiap kategori produk untuk melihat kualitas barang.
SELECT * FROM reviews
SELECT
	p.product_category_name AS kategori_produk,
	AVG(review_score) AS review_socre
FROM products p
	JOIN order_items oi
		ON oi.product_id = p.product_id
	JOIN reviews r
		ON r.order_id = oi.order_id
GROUP BY 1
-- 8. Tampilkan 5 kota (customer_city) yang memberikan kontribusi pendapatan terbesar bagi perusahaan.
SELECT 
	c.customer_city,
	SUM(oi.price) AS total_pendapatan
FROM customers c
	JOIN orders o
		ON o.customer_id = c.customer_id
	JOIN order_items oi
		ON oi.order_id = o.order_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 5;
-- 9. Bagaimana perbandingan jumlah transaksi antara berbagai metode pembayaran (credit_card, boleto, voucher, dsb)?
SELECT
	payment_type,
	COUNT(payment_type) AS jumlah_transaksi
from payments
GROUP BY 1;
-- 10. Siapa 10 penjual (sellers) yang memiliki total volume penjualan (jumlah item terjual) terbanyak?
SELECT
	s.seller_id,
	COUNT(order_item_id) AS jumlah_item_terjual
FROM sellers s
	JOIN order_items oi
		ON oi.seller_id = s.seller_id
GROUP BY 1
ORDER BY 2 DESC
LIMIT 10;
--------------------------------------------------------------------------------
-- LOGISTICS & OPERATIONAL EFFICIENCY
--------------------------------------------------------------------------------
-- 11. Berapa rata-rata waktu yang dibutuhkan (dalam hari) dari saat pesanan dibayar hingga sampai ke tangan pelanggan?
SELECT 
    AVG(
        EXTRACT(EPOCH FROM (order_delivered_customer_date - order_approved_at)) 
        / 86400
    ) AS rata_rata_hari_pengiriman
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_approved_at IS NOT NULL;
-- 12. Identifikasi 5 negara bagian (state) dengan rata-rata waktu pengiriman paling lambat.
SELECT
	c.customer_state,
	AVG(
        EXTRACT(EPOCH FROM (o.order_delivered_customer_date - o.order_approved_at)) 
        / 86400
    ) AS rata_rata_hari_pengiriman
FROM customers c
	JOIN orders o
		ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_approved_at IS NOT NULL
GROUP BY 1
ORDER BY 2 DESC
LIMIT 5;
-- 13. Berapa persentase pesanan yang sampai di tangan pelanggan melewati (lebih lambat dari) tanggal estimasi pengiriman?
SELECT * FROM orders
SELECT
	c.customer_state,
	COUNT(*) AS total_order,
	SUM(
		CASE WHEN
			o.order_delivered_customer_date > o.order_estimated_delivery_date
				THEN 1 ELSE 0 END
	) AS total_terlambat,
	SUM(
		CASE
			WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
				THEN 1 ELSE 0 END
	)::numeric * 100 / COUNT(*) AS presentase_terlambat
FROM customers c
	JOIN orders o 
		ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
	AND o.order_delivered_customer_date IS NOT NULL
	AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY 1
ORDER BY 4 DESC;
-- 14. Apakah ada korelasi antara biaya ongkos kirim (freight_value) dengan skor ulasan? (Tampilkan rata-rata skor ulasan per rentang harga ongkir).
SELECT
    FLOOR(oi.freight_value / 10) * 10 AS rentang_ongkir,
    ROUND(AVG(r.review_score), 2) AS rata_rata_review_score
FROM order_items oi
JOIN reviews r
    ON r.order_id = oi.order_id
WHERE oi.freight_value IS NOT NULL
  AND r.review_score IS NOT NULL
GROUP BY FLOOR(oi.freight_value / 10) * 10
ORDER BY 1 ASC
--------------------------------------------------------------------------------
-- LEVEL 4: ADVANCED ANALYTICS (Window Functions, CTEs & Customer Behavior)
--------------------------------------------------------------------------------

-- 15. Tren Bulanan: Tampilkan total pendapatan (revenue) dan jumlah pesanan untuk setiap bulan selama tahun 2017-2018.
SELECT
	TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') as tahun,
	SUM(oi.price) AS revenue,
	COUNT(DISTINCT o.order_id) AS jumlah_pesanan
FROM orders o 
	JOIN order_items oi
		ON oi.order_id = o.order_id
	WHERE o.order_purchase_timestamp >= '2017-01-01' AND o.order_purchase_timestamp < '2019-01-01'
GROUP BY 1
ORDER BY 1;
-- 16. Monthly Growth: Hitung persentase pertumbuhan pendapatan dari bulan ke bulan (Month-over-Month Growth).
WITH monthly_revenue AS (
    SELECT
        TO_CHAR(o.order_purchase_timestamp, 'YYYY-MM') AS bulan,
        SUM(oi.price) AS revenue
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2019-01-01'
    GROUP BY 1
)
SELECT
    bulan,
    revenue,
    LAG(revenue) OVER (ORDER BY bulan) AS revenue_bulan_lalu,
    ROUND(
        100.0 * (revenue - LAG(revenue) OVER (ORDER BY bulan))
              / NULLIF(LAG(revenue) OVER (ORDER BY bulan), 0),
        2
    ) AS persen_pertumbuhan
FROM monthly_revenue
ORDER BY bulan;
-- 17. Retention Analysis: Tampilkan daftar pelanggan (customer_unique_id) yang melakukan pembelian lebih dari satu kali (Repeat Order).
SELECT
	c.customer_unique_id,
	COUNT(o.order_id) AS repeat_order
FROM customers c
	JOIN orders o 
		ON o.customer_id = c.customer_id
GROUP BY 1
HAVING COUNT(o.order_id) > 1
ORDER BY 1;
-- 18. Pareto Analysis: Hitung berapa persentase total pendapatan yang dihasilkan oleh 20% kategori produk teratas.
WITH kategori_revenue AS (
    SELECT
        p.product_category_name,
        SUM(oi.price) AS revenue
    FROM products p
    JOIN order_items oi ON oi.product_id = p.product_id
    GROUP BY 1
),
ranked AS (
    SELECT
        product_category_name,
        revenue,
        NTILE(5) OVER (ORDER BY revenue DESC) AS kuintil
    FROM kategori_revenue
)
SELECT
    ROUND(100.0 * SUM(CASE WHEN kuintil = 1 THEN revenue END) / SUM(revenue), 2)
        AS persen_revenue_dari_top_20_persen_kategori
FROM ranked;
-- 19. Seller Ranking: Berikan peringkat (Rank) untuk setiap penjual berdasarkan pendapatan di wilayah (state) asal penjual tersebut.
WITH seller_revenue AS (
    SELECT
        s.seller_id,
        s.seller_state,
        SUM(oi.price) AS total_revenue
    FROM sellers s
    JOIN order_items oi ON oi.seller_id = s.seller_id
    GROUP BY 1, 2
)
SELECT
    seller_id,
    seller_state,
    total_revenue,
    RANK() OVER (PARTITION BY seller_state ORDER BY total_revenue DESC) AS peringkat
FROM seller_revenue
ORDER BY seller_state, peringkat;
-- 20. Customer Lifetime Value (Basic): Hitung total pengeluaran kumulatif untuk setiap pelanggan dari transaksi pertama hingga terakhir mereka.
SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id)AS total_transaksi,
    SUM(oi.price + oi.freight_value) AS total_pengeluaran,
    MIN(o.order_purchase_timestamp) AS transaksi_pertama,
    MAX(o.order_purchase_timestamp) AS transaksi_terakhir
FROM customers c
	JOIN orders o
		ON o.customer_id = c.customer_id
	JOIN order_items oi
		ON oi.order_id = o.order_id
WHERE o.order_status != 'canceled'
GROUP BY 1
ORDER BY total_pengeluaran DESC;