import mysql.connector
import random
random.seed(42)
from datetime import datetime, timedelta
from ayarlar import VT_AYARLARI

# Veritabanina baglanildi
baglanti = mysql.connector.connect(**VT_AYARLARI)
imlec = baglanti.cursor()
# 10 egitim calismasi uretildi
for i in range(10):
    # Rastgele bir model secildi (1-6 arasi)
    model_id = random.randint(1,6)

    # Yaprak modelleri (1-4) yaprak veri setini, domates modelleri domates setini kullanildi
    if model_id <= 4:
        versiyon_id = random.choice([1, 2])
    else:
        versiyon_id = 3

    # Calismayi baslatan kullanici (2-5 arasi)
    baslatan_id = random.randint(2, 5)

    # Baslangic: 1-30 gun once, bitis: 1-5 saat sonra
    baslangic = datetime.now() - timedelta(days=random.randint(1, 30))
    bitis = baslangic + timedelta(hours=random.randint(1, 5))

    imlec.execute(
        "INSERT INTO egitim_calismalari (model_id, versiyon_id, baslatan_id, baslangic_zamani, bitis_zamani, durum, toplam_epoch) VALUES (%s, %s, %s, %s, %s, %s, %s)",
        (model_id, versiyon_id, baslatan_id, baslangic, bitis, 'tamamlandi', 30)
    )

baglanti.commit()
print("Calismalar eklendi")
# Her calismaya 4 hiperparametre ekle
# Bu calismalarda dropout 0 olacak, ileride ezberleme (overfitting) gosterecekler
ezberleyen_calismalar = [3, 7]

for calisma_id in range(1, 11):
    ogrenme_hizi = random.choice([0.01, 0.001, 0.0001])
    batch = random.choice([16, 32, 64])
    optimizer = random.choice(['Adam', 'SGD'])

    if calisma_id in ezberleyen_calismalar:
        dropout = 0
    else:
        dropout = random.choice([0.3, 0.4, 0.5])

    # (hiperparametre_id, deger) ciftleri: 1 learning_rate, 2 batch_size, 3 optimizer, 4 dropout
    ayarlar = [(1, ogrenme_hizi), (2, batch), (3, optimizer), (4, dropout)]

    for hiperparametre_id, deger in ayarlar:
        imlec.execute(
            "INSERT INTO calisma_hiperparametreleri (calisma_id, hiperparametre_id, deger) VALUES (%s, %s, %s)",
            (calisma_id, hiperparametre_id, str(deger))
        )

baglanti.commit()
print("Hiperparametreler eklendi")
# Her calisma icin 30 epoch'luk metrik uret
for calisma_id in range(1, 11):
    for epoch in range(1, 31):
        # Egitim loss'u epoch ilerledikce duser (kucuk rastgele oynama ile)
        egitim_loss = 1.0 / (1 + 0.2 * epoch) + random.uniform(-0.01, 0.01)

        # Dogrulama loss'u normalde egitimden biraz yuksek
        dogrulama_loss = egitim_loss + 0.05 + random.uniform(-0.01, 0.01)

        # Ezberleyen calismalarda belli bir epoch'tan sonra dogrulama loss'u yukselir
        if calisma_id in ezberleyen_calismalar and epoch > 15:
            dogrulama_loss = dogrulama_loss + 0.03 * (epoch - 15)

        degerler = {'egitim': egitim_loss, 'dogrulama': dogrulama_loss}

        for asama, loss in degerler.items():
            # Loss dustukce dogruluk artar
            accuracy = min(0.99, 1 - loss * 0.6)
            f1 = accuracy - 0.02

            # (metrik_id, deger): 1 loss, 2 accuracy, 3 f1_score
            metrikler = [(1, loss), (2, accuracy), (3, f1)]

            for metrik_id, deger in metrikler:
                imlec.execute(
                    "INSERT INTO epoch_metrikleri (calisma_id, metrik_id, epoch_no, asama, deger) VALUES (%s, %s, %s, %s, %s)",
                    (calisma_id, metrik_id, epoch, asama, round(deger, 6))
                )

baglanti.commit()
print("Epoch metrikleri eklendi")




