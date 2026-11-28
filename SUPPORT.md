# FetchThings Support

*[Türkçe aşağıda](#fetchthings-destek)*

FetchThings is a download manager for macOS. It splits a file into parts and downloads them over several connections at once, and it can pause and resume downloads.

## Getting help

Report a problem or ask a question by opening an issue:
**https://github.com/Tetracon05/FetchThings/issues**

Please include:
- your macOS version and the FetchThings version (FetchThings > About FetchThings),
- what you did, what you expected and what happened instead,
- the link you were downloading, if you can share it. Remove any user name, password or token from it first.

Do not post passwords, cookies or private links in an issue: issues are public.

## Requirements

macOS 15 Sequoia or later.

## Frequently asked questions

**How do I add a download?**
Click the + button (or press ⌘N), then paste one or more links. You can also drag links or a text file of links onto the window.

**A download does not resume from where it stopped.**
Resuming needs the server to support partial downloads (HTTP range requests). If it does not, FetchThings has to start that file again from the beginning, using a single connection.

**Downloads are waiting and do not start.**
FetchThings waits while the Mac is offline. By default it also waits on a connection that uses Low Data Mode. You can change this in Settings > Network, or click "Download Anyway" in the banner.

**Downloads are slower than expected.**
Check the speed mode at the bottom of the sidebar. Low and Normal limit the speed; High is unlimited. You can change the Low and Normal limits in Settings > Network.

**Which links can FetchThings download?**
Direct `http://` and `https://` links to files. It does not download from streaming sites, torrents or other protocols.

**Where are my files saved?**
In the folder shown in Settings > General (Downloads by default). You can choose another folder for each download in the Add window.

**Where are my settings and the download list stored?**
On your Mac only. See the [Privacy Policy](PRIVACY.md).

---

# FetchThings Destek

FetchThings, macOS için bir indirme yöneticisidir. Dosyaları parçalara bölüp aynı anda birden çok bağlantıyla indirir; indirmeleri duraklatıp kaldığı yerden sürdürebilir.

## Yardım almak

Bir sorunu bildirmek ya da soru sormak için bir kayıt (issue) açın:
**https://github.com/Tetracon05/FetchThings/issues**

Lütfen şunları ekleyin:
- macOS sürümünüz ve FetchThings sürümü (FetchThings > FetchThings Hakkında),
- ne yaptığınız, ne beklediğiniz ve bunun yerine ne olduğu,
- paylaşabiliyorsanız indirdiğiniz bağlantı. İçinde kullanıcı adı, parola veya erişim anahtarı varsa önce bunları silin.

Kayıtlar herkese açıktır: parola, çerez ya da özel bağlantı paylaşmayın.

## Gereksinimler

macOS 15 Sequoia veya sonrası.

## Sık sorulan sorular

**Nasıl indirme eklerim?**
+ düğmesine tıklayın (veya ⌘N'ye basın) ve bir ya da daha fazla bağlantı yapıştırın. Bağlantıları ya da bağlantı içeren bir metin dosyasını pencereye sürükleyip bırakabilirsiniz.

**İndirme kaldığı yerden devam etmiyor.**
Kaldığı yerden devam edebilmek için sunucunun parça parça indirmeyi (HTTP aralık istekleri) desteklemesi gerekir. Desteklemiyorsa FetchThings o dosyayı tek bağlantıyla baştan indirmek zorundadır.

**İndirmeler bekliyor ve başlamıyor.**
FetchThings, Mac çevrim dışıyken bekler. Varsayılan olarak Düşük Veri Modu kullanan bir bağlantıda da bekler. Bunu Ayarlar > Ağ bölümünden değiştirebilir ya da uyarı şeridindeki "Yine de İndir" düğmesine tıklayabilirsiniz.

**İndirmeler beklenenden yavaş.**
Kenar çubuğunun altındaki hız modunu kontrol edin. Düşük ve Normal hızı sınırlar; Yüksek sınırsızdır. Düşük ve Normal sınırlarını Ayarlar > Ağ bölümünden değiştirebilirsiniz.

**FetchThings hangi bağlantıları indirebilir?**
Dosyalara giden doğrudan `http://` ve `https://` bağlantılarını. Video akışı sitelerinden, torrent veya başka protokollerden indirme yapmaz.

**Dosyalarım nereye kaydediliyor?**
Ayarlar > Genel bölümünde gösterilen klasöre (varsayılan olarak İndirilenler). Ekle penceresinde her indirme için başka bir klasör seçebilirsiniz.

**Ayarlarım ve indirme listem nerede saklanıyor?**
Yalnızca Mac'inizde. [Gizlilik Politikası](PRIVACY.md)'na bakın.
