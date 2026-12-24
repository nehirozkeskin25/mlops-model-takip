DROP DATABASE IF EXISTS mlops;
CREATE DATABASE mlops;
USE mlops;

-- Kullanıcı bilgilerini tutan tablo.
CREATE TABLE kullanicilar (
    kullanici_id INT PRIMARY KEY AUTO_INCREMENT,
    ad_soyad VARCHAR(100) NOT NULL,
    eposta VARCHAR(150) NOT NULL UNIQUE,
    rol ENUM('arastirmaci','muhendis','yonetici') NOT NULL,
    kayit_tarihi DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Veri seti bilgilerini tutan tablo.
CREATE TABLE veri_setleri (
    veri_seti_id INT PRIMARY KEY AUTO_INCREMENT,
    ad VARCHAR(100) NOT NULL UNIQUE,
    kaynak VARCHAR(200),
    veri_turu ENUM('goruntu','metin','tablo','ses') NOT NULL
);

-- Model mimari bilgilerini tutan tablo.
CREATE TABLE model_mimarileri (
    mimari_id INT PRIMARY KEY AUTO_INCREMENT,
    mimari_adi VARCHAR(50) NOT NULL UNIQUE,
    model_tipi ENUM('CNN','Transformer','RNN','Agac_Tabanli','Klasik_ML') NOT NULL,
    cerceve VARCHAR(30)
);

-- Hiperparametre bilgilerini tutan tablo.
CREATE TABLE hiperparametreler (
    hiperparametre_id INT PRIMARY KEY AUTO_INCREMENT,
    ad VARCHAR(50) NOT NULL UNIQUE,
    deger_tipi ENUM('tamsayi','ondalik','metin') NOT NULL,
    aciklama VARCHAR(200)
);

-- Metrik tanımları bilgilerini tutan tablo.
CREATE TABLE metrik_tanimlari (
    metrik_id INT PRIMARY KEY AUTO_INCREMENT,
    metrik_adi VARCHAR(30) NOT NULL UNIQUE,
    iyilik_yonu ENUM('yuksek_iyi','dusuk_iyi') NOT NULL,
    min_deger DECIMAL(10,6),
    max_deger DECIMAL(10,6)
);

-- Proje bilgilerini tutan tablo.
CREATE TABLE projeler (
    proje_id INT PRIMARY KEY AUTO_INCREMENT,
    proje_adi VARCHAR(100) NOT NULL UNIQUE,
    aciklama TEXT,
    gorev_tipi ENUM('siniflandirma','regresyon','nesne_tespiti','nlp') NOT NULL,
    olusturma_tarihi DATETIME DEFAULT CURRENT_TIMESTAMP,
    olusturan_id INT,
    FOREIGN KEY(olusturan_id) REFERENCES kullanicilar(kullanici_id)
);

-- Veri seti versiyonlarını tutan tablo.
CREATE TABLE veri_seti_versiyonlari (
    versiyon_id INT PRIMARY KEY AUTO_INCREMENT,
    versiyon_no VARCHAR(20) NOT NULL,
    egitim_orani DECIMAL(4,3),
    dogrulama_orani DECIMAL(4,3),
    test_orani DECIMAL(4,3),
    ornek_sayisi INT CHECK (ornek_sayisi > 0),
    olusturma_tarihi DATETIME DEFAULT CURRENT_TIMESTAMP,
    veri_seti_id INT,
    FOREIGN KEY(veri_seti_id) REFERENCES veri_setleri(veri_seti_id),
    CHECK (egitim_orani + dogrulama_orani + test_orani = 1),
    UNIQUE (veri_seti_id,versiyon_no)
);

-- Modelleri tutan tablo.
CREATE TABLE modeller (
    model_id INT PRIMARY KEY AUTO_INCREMENT,
    model_adi VARCHAR(100) NOT NULL,
    versiyon VARCHAR(20) NOT NULL,
    guncel_asama ENUM('gelistirme','staging','uretim','arsiv') DEFAULT 'gelistirme',
    proje_id INT,
    FOREIGN KEY (proje_id) REFERENCES projeler(proje_id),
    mimari_id INT,
    FOREIGN KEY (mimari_id) REFERENCES model_mimarileri(mimari_id),
    olusturan_id INT,
    FOREIGN KEY (olusturan_id) REFERENCES kullanicilar(kullanici_id),
    UNIQUE (proje_id,model_adi,versiyon)
);

-- Eğitim çalışmalarını tutan tablo.
CREATE TABLE egitim_calismalari (
    calisma_id INT PRIMARY KEY AUTO_INCREMENT,
    baslangic_zamani DATETIME NOT NULL,
    bitis_zamani DATETIME,
    durum ENUM('kuyrukta','calisiyor','tamamlandi','basarisiz') DEFAULT 'kuyrukta',
    toplam_epoch INT CHECK(toplam_epoch > 0),
    model_id INT,
    FOREIGN KEY (model_id) REFERENCES modeller(model_id),
    versiyon_id INT,
    FOREIGN KEY (versiyon_id) REFERENCES veri_seti_versiyonlari(versiyon_id),
    baslatan_id INT,
    FOREIGN KEY (baslatan_id) REFERENCES kullanicilar(kullanici_id)
);

-- Model aşama geçmişini tutan tablo.
CREATE TABLE model_asama_gecmisi (
    gecis_id INT PRIMARY KEY AUTO_INCREMENT,
    eski_asama VARCHAR(20),
    yeni_asama VARCHAR(20) NOT NULL,
    gecis_zamani DATETIME DEFAULT CURRENT_TIMESTAMP,
    model_id INT,
    FOREIGN KEY (model_id) REFERENCES modeller(model_id)
);

-- Çalışma hiperparametreleri tutan tablo.
CREATE TABLE calisma_hiperparametreleri (
    deger VARCHAR(50) NOT NULL,
    calisma_id INT,
    FOREIGN KEY (calisma_id) REFERENCES egitim_calismalari(calisma_id),
    hiperparametre_id INT,
    FOREIGN KEY (hiperparametre_id) REFERENCES hiperparametreler(hiperparametre_id),
    PRIMARY KEY(calisma_id,hiperparametre_id)
);

-- Epoch metriklerini tutan tablo.
CREATE TABLE epoch_metrikleri (
    kayit_id BIGINT PRIMARY KEY AUTO_INCREMENT,
    epoch_no INT NOT NULL CHECK(epoch_no >= 1),
    asama ENUM('egitim','dogrulama') NOT NULL,
    deger DECIMAL(10,6) NOT NULL,
    kayit_zamani DATETIME DEFAULT CURRENT_TIMESTAMP,
    calisma_id INT,
    FOREIGN KEY (calisma_id) REFERENCES egitim_calismalari(calisma_id),
    metrik_id INT,
    FOREIGN KEY (metrik_id) REFERENCES metrik_tanimlari(metrik_id),
    UNIQUE(calisma_id,metrik_id,epoch_no,asama)
);    

-- Çalışma uyarılarını tutan tablo.
CREATE TABLE calisma_uyarilari (
    uyari_id INT PRIMARY KEY AUTO_INCREMENT,
    uyari_tipi ENUM('overfitting','gecersiz_metrik','uzun_sure') NOT NULL,
    mesaj VARCHAR(255),
    olusma_zamani DATETIME DEFAULT CURRENT_TIMESTAMP,
    calisma_id INT,
    FOREIGN KEY (calisma_id) REFERENCES egitim_calismalari(calisma_id)
);

-- SABİT VERİLER
INSERT INTO metrik_tanimlari (metrik_adi, iyilik_yonu, min_deger , max_deger) VALUES
('loss', 'dusuk_iyi', 0, NULL),
('accuracy', 'yuksek_iyi', 0, 1),
('f1_score', 'yuksek_iyi', 0, 1);
    
INSERT INTO hiperparametreler (ad, deger_tipi, aciklama) VALUES
('learning_rate' , 'ondalik' , 'Ogrenme hizi; modelin her adimda ne kadar guncellenecegi' ),
('batch_size' , 'tamsayi' , 'Modelin bir seferde baktigi ornek sayisi'),
('optimizer' , 'metin' , 'Agirliklari guncelleyen algoritma (Adam, SGD)'),
('dropout' , 'ondalik' , 'Ezberlemeyi azaltmak icin rastgele kapatilan noron orani');

INSERT INTO model_mimarileri (mimari_adi, model_tipi, cerceve) VALUES
('ResNet50' , 'CNN' , 'PyTorch'),
('VGG16' , 'CNN' , 'TensorFlow'),
('EfficientNet-B0' , 'CNN' ,'PyTorch'),
('ViT-Base' , 'Transformer' , 'PyTorch'),
('RandomForest' , 'Agac_Tabanli' , 'scikit-learn');

INSERT INTO veri_setleri (ad , kaynak , veri_turu) VALUES
('Yaprak Fotograflari', 'PlantVillage', 'goruntu'),
('Domates Yapraklari' , 'Kaggle' , 'goruntu');

INSERT INTO veri_seti_versiyonlari (veri_seti_id , versiyon_no , ornek_sayisi , egitim_orani , dogrulama_orani , test_orani) VALUES
(1 , 'v1' ,10000  , 0.700 , 0.150 , 0.150),
(1 , 'v2' , 9600 , 0.700 , 0.150 , 0.150),
(2 ,'v1' , 5000 , 0.800 , 0.100 , 0.100);

INSERT INTO kullanicilar (ad_soyad , eposta , rol) VALUES
('Nehir Ozkeskin' , 'nehir@mlops.com' , 'yonetici'),
('Ahmet Yildiz' , 'ahmet@mlops.com' , 'muhendis'),
('Zeynep Kaya', 'zeynep@mlops.com', 'arastirmaci'),
('Mert Demir' , 'mert@mlops.com' , 'muhendis'),
('Elif Sahin' , 'elif@mlops.com' , 'arastirmaci');

INSERT INTO projeler (proje_adi, aciklama, gorev_tipi, olusturan_id) VALUES
('Yaprak Hastalik Tespiti' , 'Yaprak fotograflarindan hastalikli veya saglikli siniflandirmasi' , 'siniflandirma' ,	1),
('Domates Hastalik Turu' , 	'Domates yapraklarinda hastalik turunu belirleme' ,	'siniflandirma' , 2);

INSERT INTO modeller (proje_id, mimari_id, model_adi, versiyon, olusturan_id) VALUES
(1 , 1 , 'yaprak_resnet' , 'v1.0' ,	2),
(1 , 1 ,'yaprak_resnet' , 'v1.1' , 2),
(1 , 3 ,'yaprak_effnet'	,'v1.0' , 4),
(1 , 4 , 'yaprak_vit'  , 'v1.0' , 3),
(2 , 2 ,'domates_vgg' ,	'v1.0'  , 4),
(2 , 1 , 'domates_resnet', 'v1.0' , 5);

-- VIEWLAR

-- Her modelin proje ve mimari adiyla birlikte ozeti
CREATE VIEW v_model_ozet AS
SELECT m.model_id, m.model_adi, m.versiyon, m.guncel_asama,
       p.proje_adi, mm.mimari_adi
FROM modeller m
JOIN projeler p ON m.proje_id = p.proje_id
JOIN model_mimarileri mm ON m.mimari_id = mm.mimari_id;

-- Her calismanin son epoch'taki dogrulama accuracy degeri 
CREATE VIEW v_calisma_sonuclari AS
SELECT ec.calisma_id, m.model_adi, m.versiyon, em.deger AS dogrulama_accuracy
FROM egitim_calismalari ec
JOIN modeller m ON ec.model_id = m.model_id
JOIN epoch_metrikleri em ON em.calisma_id = ec.calisma_id
WHERE em.metrik_id = 2
  AND em.asama = 'dogrulama'
  AND em.epoch_no = ec.toplam_epoch;

-- Her calismanin hiperparametreleri, model ve ayar adlariyla
CREATE VIEW v_calisma_ayarlari AS
SELECT ch.calisma_id, m.model_adi, h.ad AS hiperparametre, ch.deger
FROM calisma_hiperparametreleri ch
JOIN hiperparametreler h ON ch.hiperparametre_id = h.hiperparametre_id
JOIN egitim_calismalari ec ON ch.calisma_id = ec.calisma_id
JOIN modeller m ON ec.model_id = m.model_id;

-- FUNCTIONLAR

DELIMITER $$

-- Verilen calismanin egitim suresini dakika olarak dondurur
CREATE FUNCTION fn_egitim_suresi(aranan_calisma_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE sure_dakika INT;

    SELECT TIMESTAMPDIFF(MINUTE, baslangic_zamani, bitis_zamani)
    INTO sure_dakika
    FROM egitim_calismalari
    WHERE calisma_id = aranan_calisma_id;

    RETURN sure_dakika;
END$$

DELIMITER ;

-- TRIGGERLAR

DELIMITER $$

-- Bir modelin asamasi degisince eski ve yeni asamayi gecmis tablosuna yazar
CREATE TRIGGER trg_model_asama_gecmisi
AFTER UPDATE ON modeller
FOR EACH ROW
BEGIN
    IF OLD.guncel_asama <> NEW.guncel_asama THEN
        INSERT INTO model_asama_gecmisi (model_id, eski_asama, yeni_asama)
        VALUES (NEW.model_id, OLD.guncel_asama, NEW.guncel_asama);
    END IF;
END$$

DELIMITER ;

-- STORED PROCEDURELAR

DELIMITER $$

-- Modelin asamasini degistirir; staging'den gecmeyen model uretime alinamaz
CREATE PROCEDURE sp_model_asama_degistir(IN secilen_model_id INT, IN hedef_asama VARCHAR(20))
BEGIN
    DECLARE mevcut_asama VARCHAR(20);

    -- Modelin su anki asamasini bul
    SELECT guncel_asama INTO mevcut_asama
    FROM modeller
    WHERE model_id = secilen_model_id;

    -- Is kurali: gelistirmeden direkt uretime gecilemez
    IF mevcut_asama = 'gelistirme' AND hedef_asama = 'uretim' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Model once staging asamasindan gecmeli';
    END IF;

    -- Asamayi guncelle (gecmis kaydini trigger otomatik atar)
    UPDATE modeller
    SET guncel_asama = hedef_asama
    WHERE model_id = secilen_model_id;
END$$

DELIMITER ;

DELIMITER $$

-- Dogrulama loss'u yukselirken egitim loss'u dusuyorsa overfitting uyarisi yazar
CREATE TRIGGER trg_overfitting_uyarisi
AFTER INSERT ON epoch_metrikleri
FOR EACH ROW
BEGIN
    DECLARE onceki_dogrulama DECIMAL(10,6);
    DECLARE onceki_egitim DECIMAL(10,6);
    DECLARE simdiki_egitim DECIMAL(10,6);

    -- Sadece dogrulama loss'u eklendiginde ve 5. epoch'tan sonra kontrol et
    IF NEW.metrik_id = 1 AND NEW.asama = 'dogrulama' AND NEW.epoch_no > 5 THEN

        -- 5 epoch onceki dogrulama loss'u
        SELECT deger INTO onceki_dogrulama FROM epoch_metrikleri
        WHERE calisma_id = NEW.calisma_id AND metrik_id = 1
          AND asama = 'dogrulama' AND epoch_no = NEW.epoch_no - 5;

        -- 5 epoch onceki egitim loss'u
        SELECT deger INTO onceki_egitim FROM epoch_metrikleri
        WHERE calisma_id = NEW.calisma_id AND metrik_id = 1
          AND asama = 'egitim' AND epoch_no = NEW.epoch_no - 5;

        -- Bu epoch'taki egitim loss'u
        SELECT deger INTO simdiki_egitim FROM epoch_metrikleri
        WHERE calisma_id = NEW.calisma_id AND metrik_id = 1
          AND asama = 'egitim' AND epoch_no = NEW.epoch_no;

        -- Dogrulama belirgin yukseldi, egitim dustu ve daha once uyari yazilmadiysa
        IF NEW.deger > onceki_dogrulama + 0.05
           AND simdiki_egitim < onceki_egitim
           AND NOT EXISTS (SELECT 1 FROM calisma_uyarilari
                           WHERE calisma_id = NEW.calisma_id AND uyari_tipi = 'overfitting') THEN

            INSERT INTO calisma_uyarilari (calisma_id, uyari_tipi, mesaj)
            VALUES (NEW.calisma_id, 'overfitting',
                    CONCAT('Epoch ', NEW.epoch_no, ': dogrulama loss yukseliyor, egitim loss dusuyor'));
        END IF;
    END IF;
END$$

DELIMITER ;

DELIMITER $$

-- Yeni bir egitim calismasi baslatir; arsivdeki model egitilemez
CREATE PROCEDURE sp_calisma_baslat(
    IN secilen_model_id INT,
    IN secilen_versiyon_id INT,
    IN baslatan_kullanici INT,
    IN epoch_sayisi INT
)
BEGIN
    DECLARE model_asamasi VARCHAR(20);

    -- Modelin su anki asamasini bul
    SELECT guncel_asama INTO model_asamasi
    FROM modeller
    WHERE model_id = secilen_model_id;

    -- Is kurali: arsivdeki model egitilemez
    IF model_asamasi = 'arsiv' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Arsivdeki model egitilemez';
    END IF;

    -- Calismayi baslat (bitis_zamani bos, cunku henuz bitmedi)
    INSERT INTO egitim_calismalari (model_id, versiyon_id, baslatan_id, baslangic_zamani, durum, toplam_epoch)
    VALUES (secilen_model_id, secilen_versiyon_id, baslatan_kullanici, NOW(), 'calisiyor', epoch_sayisi);
END$$

DELIMITER ;

DELIMITER $$

-- Verilen calismanin 30 epoch icinde ulastigi en dusuk dogrulama loss'unu dondurur
CREATE FUNCTION fn_en_iyi_dogrulama_loss(aranan_calisma_id INT)
RETURNS DECIMAL(10,6)
READS SQL DATA
BEGIN
    DECLARE en_dusuk_loss DECIMAL(10,6);

    SELECT MIN(deger)
    INTO en_dusuk_loss
    FROM epoch_metrikleri
    WHERE calisma_id = aranan_calisma_id
      AND metrik_id = 1
      AND asama = 'dogrulama';

    RETURN en_dusuk_loss;
END$$

DELIMITER ;

DELIMITER $$

-- Eklenen metrik degeri, metrigin tanimli araliginin disindaysa uyari yazar
CREATE TRIGGER trg_gecersiz_metrik
AFTER INSERT ON epoch_metrikleri
FOR EACH ROW
BEGIN
    DECLARE alt_sinir DECIMAL(10,6);
    DECLARE ust_sinir DECIMAL(10,6);

    -- Bu metrigin izin verilen araligini bul
    SELECT min_deger, max_deger INTO alt_sinir, ust_sinir
    FROM metrik_tanimlari
    WHERE metrik_id = NEW.metrik_id;

    -- Alt sinirin altindaysa ya da (ust sinir varsa) ust sinirin ustundeyse uyari yaz
    IF NEW.deger < alt_sinir OR (ust_sinir IS NOT NULL AND NEW.deger > ust_sinir) THEN
        INSERT INTO calisma_uyarilari (calisma_id, uyari_tipi, mesaj)
        VALUES (NEW.calisma_id, 'gecersiz_metrik',
                CONCAT('Epoch ', NEW.epoch_no, ': gecersiz metrik degeri ', NEW.deger));
    END IF;
END$$

DELIMITER ;

DELIMITER $$

-- Calismakta olan bir egitimi bitirir; sadece 'calisiyor' durumundaki calisma bitirilebilir
CREATE PROCEDURE sp_calisma_bitir(IN secilen_calisma_id INT)
BEGIN
    DECLARE mevcut_durum VARCHAR(20);

    -- Calismanin su anki durumunu bul
    SELECT durum INTO mevcut_durum
    FROM egitim_calismalari
    WHERE calisma_id = secilen_calisma_id;

    -- Is kurali: calisma yoksa ya da zaten bitmisse bitirilemez
    IF mevcut_durum IS NULL OR mevcut_durum <> 'calisiyor' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Sadece calismakta olan bir egitim bitirilebilir';
    END IF;

    -- Durumu tamamlandi yap, bitis zamanini simdi olarak yaz
    UPDATE egitim_calismalari
    SET durum = 'tamamlandi', bitis_zamani = NOW()
    WHERE calisma_id = secilen_calisma_id;
END$$

DELIMITER ;
