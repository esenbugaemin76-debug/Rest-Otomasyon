# Restoran Satış Otomasyonu — ER Diyagramı (Mermaid)

> Görsel/vektörel diyagram: **`ER_Diyagram.svg`** (sunum için önerilir)
> Tarayıcıda açmak için: `ER_Diyagram_Onizleme.html`

```mermaid
erDiagram
    KATEGORILER ||--o{ MENULER : "1:N / kategoriler"
    MENULER     ||--o{ SIPARISLER : "1:N / sipariş edilir"
    ADISYONLAR  ||--o{ SIPARISLER : "1:N / satırları"
    GARSONLAR   ||--o{ SIPARISLER : "1:N / siparişi alır"
    MUSTERILER  ||--o{ ADISYONLAR : "1:N / açar"
    MASALAR     ||--o{ ADISYONLAR : "1:N / üzerinde"
    TEDARIKCILER ||--o{ TEDARIKCIMENULER : "1:N / fiyat verir"
    MENULER      ||--o{ TEDARIKCIMENULER : "1:N / tedarik edilir"

    KATEGORILER {
        int      KategoriID      PK
        nvarchar KategoriAdi     UK
        nvarchar Aciklama
        bit      AktifMi
        datetime OlusturmaTarihi
    }

    MENULER {
        int      MenuID            PK
        int      KategoriID        FK
        nvarchar MenuAdi           UK
        decimal  Fiyat
        smallint HazirlamaSuresiDk
        bit      AktifMi
    }

    MUSTERILER {
        int      MusteriID   PK
        nvarchar Ad
        nvarchar Soyad
        varchar  Telefon     UK
        nvarchar Email
        bit      AktifMi
        bit      SilindiMi
    }

    TEDARIKCILER {
        int      TedarikciID PK
        nvarchar FirmaAdi    UK
        nvarchar YetkiliKisi
        varchar  Telefon
        nvarchar Email
        bit      AktifMi
    }

    MASALAR {
        int      MasaID   PK
        varchar  MasaNo   UK
        tinyint  Kapasite
        nvarchar Bolum
        bit      AktifMi
    }

    ADISYONLAR {
        int      AdisyonID     PK
        varchar  AdisyonNo     UK
        int      MusteriID     FK
        int      MasaID        FK
        datetime AcilisTarihi
        datetime KapanisTarihi
        varchar  Durum
        decimal  IndirimOrani
        nvarchar Aciklama
    }

    SIPARISLER {
        int      SiparisID     PK
        int      AdisyonID     FK
        int      MenuID        FK
        int      GarsonID      FK
        smallint Adet
        decimal  BirimFiyat
        varchar  Durum
        datetime SiparisTarihi
        nvarchar Notlar
    }

    GARSONLAR {
        int      GarsonID     PK
        nvarchar AdSoyad      UK
        bit      AktifMi
        datetime KayitTarihi
    }

    TEDARIKCIMENULER {
        int     TedarikciID      PK, FK
        int     MenuID           PK, FK
        decimal TedarikFiyati
        tinyint TedarikSuresiGun
    }

    ISLEMLOGLARI {
        bigint   LogID      PK
        sysname  TabloAdi
        varchar  IslemTuru
        int      KayitID
        datetime LogTarihi
    }
```

## İlişki Açıklamaları

| İlişki | Kardinalite | Açıklama |
|--------|-------------|----------|
| `Kategoriler → Menuler` | 1 : N | Bir kategoriye çok menü bağlanır; her menü tek kategoriye aittir. |
| `Menuler → Siparisler` | 1 : N | Bir menü birçok sipariş satırında yer alır. |
| `Adisyonlar → Siparisler` | 1 : N | Bir adisyonun birden çok sipariş satırı olur. |
| `Musteriler → Adisyonlar` | 1 : N | Bir müşteri çok adisyon açabilir; adisyon müşterisiz de olabilir (NULL). |
| `Masalar → Adisyonlar` | 1 : N | Bir masada zaman içinde çok adisyon açılır; aynı anda yalnızca bir açık adisyon (filtreli unique index). |
| `Garsonlar → Siparisler` | 1 : N | Siparişi alan garson `Siparisler.GarsonID` ile kaydedilir (`NULL` olabilir); pasif garsona yeni sipariş atanamaz. |
| `Tedarikciler ↔ Menuler` | N : N | `TedarikciMenuler` ara tablosu ile çözülür; tedarik fiyatı ve süre burada tutulur. |
| `IslemLoglari` | Bağımsız | Trigger'lar tarafından yazılan denetim tablosu; FK ilişkisi yoktur. |

## 3N Notları

- **1N:** Tüm sütunlar atomik; adres/telefon tek alan, tekrarlayan grup yok.
- **2N:** `TedarikciMenuler` birleşik PK'sında tüm alanlar anahtar çiftine bağlı; kısmi bağımlılık yok.
- **3N:** Kategori adı, masa no, müşteri bilgisi yalnızca kendi tablosunda; adisyon toplamı saklanmaz,
  `vw_AdisyonOzet` üzerinden hesaplanır. `Siparisler.BirimFiyat` satış anı fiyatının bilinçli kopyasıdır.
