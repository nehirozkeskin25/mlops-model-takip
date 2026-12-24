import streamlit as st
import pandas as pd
import mysql.connector
from ayarlar import VT_AYARLARI

# Sayfa ayarlari (her zaman ilk Streamlit komutu olmali)
st.set_page_config(page_title="MLOps Model Takip", layout="wide")


# Veritabanina baglanti acan yardimci fonksiyon
def baglanti_ac():
    return mysql.connector.connect(**VT_AYARLARI)


# Bir SELECT sorgusunu calistirip sonucu tablo olarak dondurur
def sorgu_getir(sorgu):
    baglanti = baglanti_ac()
    tablo = pd.read_sql(sorgu, baglanti)
    baglanti.close()
    return tablo


# Tek bir sayi donduren sorgular icin (ornegin COUNT): tablonun ilk hucresini verir
def tek_deger(sorgu):
    return sorgu_getir(sorgu).iloc[0, 0]


# Bir stored procedure'i verilen parametrelerle calistirir
def prosedur_calistir(prosedur_adi, parametreler):
    baglanti = baglanti_ac()
    imlec = baglanti.cursor()
    imlec.callproc(prosedur_adi, parametreler)
    baglanti.commit()
    baglanti.close()


st.title("MLOps Model Takip Sistemi")

# Ozet kartlari: her sayfanin ustunde gorunur
kolon1, kolon2, kolon3, kolon4 = st.columns(4)
kolon1.metric("Model sayisi", tek_deger("SELECT COUNT(*) FROM modeller"))
kolon2.metric("Egitim calismasi", tek_deger("SELECT COUNT(*) FROM egitim_calismalari"))
kolon3.metric("Uyari sayisi", tek_deger("SELECT COUNT(*) FROM calisma_uyarilari"))
en_iyi = tek_deger("SELECT MAX(dogrulama_accuracy) FROM v_calisma_sonuclari")
kolon4.metric("En iyi dogrulama accuracy", f"%{float(en_iyi) * 100:.1f}")

st.divider()

# Soldaki menu
sayfa = st.sidebar.radio(
    "Sayfa sec",
    ["Modeller", "Yeni calisma", "Asama degistir", "Sonuclar ve uyarilar"]
)
st.sidebar.divider()
st.sidebar.caption("Veritabani Uygulamalari Donem Projesi")
st.sidebar.caption("Nehir Ozkeskin - 252301029")

# SAYFA 1: Modelleri listele
if sayfa == "Modeller":
    st.header("Modeller")
    modeller = sorgu_getir("SELECT * FROM v_model_ozet ORDER BY model_id")
    st.dataframe(modeller, hide_index=True)

# SAYFA 2: Yeni egitim calismasi baslat
elif sayfa == "Yeni calisma":
    st.header("Yeni egitim calismasi")

    # Secim kutulari icin veriyi cek
    modeller = sorgu_getir("SELECT model_id, model_adi, versiyon FROM modeller")
    versiyonlar = sorgu_getir(
        "SELECT v.versiyon_id, v.versiyon_no, v.ornek_sayisi, vs.ad "
        "FROM veri_seti_versiyonlari v JOIN veri_setleri vs ON v.veri_seti_id = vs.veri_seti_id"
    )
    kullanicilar = sorgu_getir("SELECT kullanici_id, ad_soyad FROM kullanicilar")

    # id'nin yaninda okunabilir ad gostermek icin sozlukler
    model_adlari = {r.model_id: f"{r.model_adi} {r.versiyon}" for r in modeller.itertuples()}
    versiyon_adlari = {r.versiyon_id: f"{r.ad} {r.versiyon_no} ({r.ornek_sayisi} ornek)" for r in versiyonlar.itertuples()}
    kullanici_adlari = {r.kullanici_id: r.ad_soyad for r in kullanicilar.itertuples()}

    secilen_model = st.selectbox("Model", model_adlari.keys(), format_func=lambda i: model_adlari[i])
    secilen_versiyon = st.selectbox("Veri seti versiyonu", versiyon_adlari.keys(), format_func=lambda i: versiyon_adlari[i])
    secilen_kullanici = st.selectbox("Baslatan", kullanici_adlari.keys(), format_func=lambda i: kullanici_adlari[i])
    epoch_sayisi = st.number_input("Epoch sayisi", min_value=1, value=30)

    if st.button("Calismayi baslat"):
        try:
            prosedur_calistir("sp_calisma_baslat",
                              [secilen_model, secilen_versiyon, secilen_kullanici, epoch_sayisi])
            st.success("Calisma baslatildi")
        except mysql.connector.Error as hata:
            st.error(f"Hata: {hata.msg}")

    # Calisan bir egitimi bitir
    st.divider()
    st.subheader("Calisan bir egitimi bitir")
    calisanlar = sorgu_getir("SELECT calisma_id FROM egitim_calismalari WHERE durum = 'calisiyor' ORDER BY calisma_id")

    if calisanlar.empty:
        st.info("Su an calismakta olan egitim yok.")
    else:
        bitirilecek = st.selectbox("Bitirilecek calisma", calisanlar["calisma_id"])
        if st.button("Calismayi bitir"):
            try:
                prosedur_calistir("sp_calisma_bitir", [bitirilecek])
                st.success("Calisma tamamlandi")
            except mysql.connector.Error as hata:
                st.error(f"Hata: {hata.msg}")
                
# SAYFA 3: Modelin asamasini degistir (guncelleme)
elif sayfa == "Asama degistir":
    st.header("Model asamasini degistir")

    modeller = sorgu_getir("SELECT model_id, model_adi, versiyon, guncel_asama FROM modeller")
    model_adlari = {r.model_id: f"{r.model_adi} {r.versiyon} (su an: {r.guncel_asama})" for r in modeller.itertuples()}

    secilen_model = st.selectbox("Model", model_adlari.keys(), format_func=lambda i: model_adlari[i])
    hedef_asama = st.selectbox("Yeni asama", ["gelistirme", "staging", "uretim", "arsiv"])

    if st.button("Asamayi degistir"):
        try:
            prosedur_calistir("sp_model_asama_degistir", [secilen_model, hedef_asama])
            st.success("Asama degistirildi")
        except mysql.connector.Error as hata:
            st.error(f"Hata: {hata.msg}")

    # Trigger'in tuttugu gecmis
    st.subheader("Asama gecmisi")
    gecmis = sorgu_getir(
        "SELECT g.gecis_zamani, m.model_adi, m.versiyon, g.eski_asama, g.yeni_asama "
        "FROM model_asama_gecmisi g JOIN modeller m ON g.model_id = m.model_id "
        "ORDER BY g.gecis_zamani DESC"
    )
    st.dataframe(gecmis, hide_index=True)

# SAYFA 4: Sonuclar, uyarilar ve loss grafigi
elif sayfa == "Sonuclar ve uyarilar":
    st.header("Calisma sonuclari")
    sonuclar = sorgu_getir("SELECT * FROM v_calisma_sonuclari ORDER BY dogrulama_accuracy DESC")
    st.dataframe(sonuclar, hide_index=True)

    st.subheader("Uyarilar")
    uyarilar = sorgu_getir("SELECT calisma_id, uyari_tipi, mesaj, olusma_zamani FROM calisma_uyarilari")
    st.dataframe(uyarilar, hide_index=True)

    # Secilen calismanin egitim ve dogrulama loss egrisi
    st.subheader("Loss grafigi")
    tum_calismalar = sorgu_getir("SELECT calisma_id FROM egitim_calismalari ORDER BY calisma_id")
    secilen_calisma = st.selectbox("Calisma", tum_calismalar["calisma_id"])
    grafik_verisi = sorgu_getir(
        f"SELECT epoch_no, asama, deger FROM epoch_metrikleri "
        f"WHERE calisma_id = {secilen_calisma} AND metrik_id = 1"
    )

    # Metrigi olmayan calisma secilirse bos grafik yerine bilgi kutusu goster
    if grafik_verisi.empty:
        st.info("Bu calisma icin henuz metrik kaydi yok.")
    else:
        grafik_tablosu = grafik_verisi.pivot(index="epoch_no", columns="asama", values="deger").astype(float)
        st.line_chart(grafik_tablosu)