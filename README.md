# MLOps Model Eğitim ve Metrik Takip Sistemi

Yapay zeka modelleri farklı ayarlarla defalarca eğitiliyor ve her eğitimde loss, accuracy gibi değerler ortaya çıkıyor. Bu projede bu eğitimleri, kullanılan ayarları ve her epoch'un sonuçlarını kaydeden bir veritabanı yaptım. Veritabanı ezberleyen modelleri trigger ile kendisi fark edip uyarı yazıyor, kurallara uymayan aşama geçişlerini de engelliyor. Örnek senaryo olarak yaprak fotoğraflarından bitki hastalığı tespiti yapan modelleri seçtim.

## Özellikler

- 13 tablolu ilişkisel veritabanı (MySQL)
- Ezberleyen modeli otomatik yakalayan trigger
- Aşama geçişlerini kontrol eden stored procedure'ler
- Her eğitimin sonucunu gösteren view'lar
- Listeleme, ekleme ve güncelleme yapılabilen Streamlit arayüzü

## E-R Diyagramı

![E-R Diyagramı](mlops_er_diyagrami.png)

## Kullanılan Teknolojiler

- MySQL, MySQL Workbench
- Python, Streamlit, pandas, mysql-connector-python

## Dosyalar

| Dosya | Açıklama |
| --- | --- |
| `mlops_kurulum.sql` | Veritabanını kurar: tablolar, veriler, view, function, procedure, trigger |
| `veri_uret.py` | Eğitim çalışmalarını ve epoch metriklerini üretir |
| `arayuz.py` | Streamlit arayüzü |
| `ayarlar_ornek.py` | Bağlantı ayarları şablonu |

## Çalıştırma

1. Kütüphaneleri kur:
   ```
   pip install mysql-connector-python pandas streamlit
   ```
2. `ayarlar_ornek.py` dosyasını kopyalayıp adını `ayarlar.py` yap, kendi MySQL şifreni yaz.
3. MySQL Workbench'te `mlops_kurulum.sql` dosyasını çalıştır.
4. Verileri üret:
   ```
   python veri_uret.py
   ```
5. Arayüzü başlat:
   ```
   streamlit run arayuz.py
   ```

---

*Veritabanı Uygulamaları dersi kapsamında geliştirilmiştir. Veriler Python ile üretilmiş yapay verilerdir.*