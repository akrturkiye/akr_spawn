# akr_spawn

[English](README.md) · **Türkçe**

Bigrise Technologies · FiveM / QBox · [akr_multicharacter](https://github.com/akrturkiye/akr_multicharacter/blob/main/README.tr.md)

GTA V'in oyun içi haritasında son konumu, sabit doğma noktalarını ve karakterin mülklerini gösteren Türkçe ve İngilizce seçim ekranı. Sunucu, seçimi onaylarken karakter sahipliğini ve mülk erişimini tekrar kontrol eder.

## akr_multicharacter için QBox sunucu korumaları

`akr_spawn` ile `akr_multicharacter` birlikte kullanıldığında iki korumayı da sunucu başına bir kez `qbx_core` içinde uygulayın. QBox 1.24.1'de `characters.useExternalCharacters = true` yerleşik menüyü gizler. İstemciler sunucuda kayıtlı eski karakter işlemlerine hâlâ erişebilir.

1. **`qbx_core/server/character.lua`** içinde harici modda yerleşik karakter işlemlerinin ve eski silme olayının kaydını durdurun. Böylece mevcut karakterle girişte AKR, QBox oturumunu açmadan önce `ResolveDestination` ile seçilen konuma erişimi doğrular. Eski oluşturma işlemi üzerinden AKR'nin yaş ve uyruk denetimlerinin atlanması da önlenir.
2. **`qbx_core/server/player.lua`** içinde ayrı silme callback'ini yalnızca yerleşik modda kaydedin. Bu sayede AKR'nin tam adla silme onayı korunur. `DeleteCharacter` sunucu export'unu yerinde bırakın.

Her iki kod değişikliği için [kurulum kılavuzunu](https://github.com/akrturkiye/akr_multicharacter/blob/main/README.tr.md#kurulum) izleyin. QBox güncellemelerinden sonra [check_core.lua](https://github.com/akrturkiye/akr_multicharacter/blob/main/tests/check_core.lua) kontrolünü tekrarlayın. Korumalar karakter yönetimiyle ilgilidir. `akr_spawn` içinde ek değişiklik gerekmez.

## V1.2’den güncelleme

Özel ayarlarınızı yedekleyin ve iki kaynağın da V1.3 paketlerini eksiksiz kurun. Arayüz mesajları değiştiği için aynı kaynağın Lua ve web dosyalarını birlikte güncelleyin. Özel ayarlarınızı geri yükleyip sunucuyu yeniden başlatın. Mevcut QBox korumaları ve veritabanı yapısı aynı kalır.

## Kurulum

1. OneSync'i etkinleştirin. [Manifestteki](fxmanifest.lua) `ox_lib`, `oxmysql`, `qbx_core`, `qbx_properties` ve `illenium-appearance` kaynaklarını ve bağımlılıklarını kurun. `players`, `playerskins` ve `properties` tabloları mevcutsa ek SQL gerekmez. NUI derleme gerektirmez.
2. Kaynağı `resources/[AKR]/akr_spawn/` dizinine çıkarın. `fxmanifest.lua` doğrudan bu dizinde olmalıdır. Klasör adında `-main` ekini bırakmayın.
3. [akr_multicharacter kurulumunu](https://github.com/akrturkiye/akr_multicharacter/blob/main/README.tr.md) tamamlayın. İki QBox koruması o depoda açıklanmıştır. `akr_spawn` karakter girişini başlatan bir kaynakla birlikte çalışır. Tek başına başlatıldığında seçim ekranı otomatik açılmaz.
4. `qbx_spawn` ve aynı anda açılabilecek diğer doğma menülerini devre dışı bırakın. FiveM'in `spawnmanager` kaynağı açık kalmalıdır. `server.cfg` içinde bağımlılıklardan sonra aşağıdaki sırayı kullanın. Zaten `ensure [AKR]` kullanıyorsanız bu iki satırı ayrıca eklemeyin.

```cfg
ensure akr_spawn
ensure akr_multicharacter
```

QBox dosyalarını değiştirdiyseniz sunucuyu tamamen yeniden başlatın.

## Arayüz dili

`akr_multicharacter` ve `akr_spawn` aynı `akr_locale` ayarını kullanır. Ayar yoksa veya desteklenmeyen bir değer girilirse **iki ekran da varsayılan olarak İngilizce açılır**. Bu durumda `qb_locale` Türkçe olsa bile AKR İngilizce kalır.

`server.cfg` dosyasına `ensure [AKR]` veya ayrı AKR başlatma satırlarından önce aşağıdaki satırlardan birini ekleyin. Ayarın oyunculara iletilmesi için `setr` kullanın.

| Dil | `server.cfg` satırı |
| --- | --- |
| İngilizce (varsayılan) | `setr akr_locale "en"` |
| Türkçe | `setr akr_locale "tr"` |

Bu kaynağın metinlerini [locales/en.json](locales/en.json) veya [locales/tr.json](locales/tr.json) dosyasından düzenleyin. JSON anahtarlarını koruyun. Eksik çeviriler için İngilizce karşılıklar kullanılır. Yeni bir dil eklemek için her iki kaynakta da `en.json` dosyasını kopyalayın, dosya adı olarak iki harfli dil kodunu kullanın ve `akr_locale` değerini bu koda ayarlayın.

Değişiklikten sonra sunucuyu yeniden başlatın. Daire seçimi ve görünüm düzenleme dahil diğer kaynaklar kendi dil ayarlarını kullanır.

[config.lua](config.lua) dosyasındaki konum adları ve veritabanındaki mülk adları olduğu gibi gösterilir.

## Doğma noktaları

[config.lua](config.lua) içindeki `spawns` listesini düzenleyin. Her satırda görünen ad ve `vec4(x, y, z, yön)` bulunur. Aşağıdaki örnek iki sabit nokta tanımlar.

```lua
return {
    spawns = {
        { label = 'Legion Square', coords = vec4(195.17, -933.77, 29.7, 144.5) },
        { label = 'Paleto Bay', coords = vec4(80.35, 6424.12, 31.67, 45.5) },
    }
}
```

Ayarlar kaynak başlarken okunur. Liste önce geçerli son konumu, ardından sabit noktaları dosyadaki sırayla ve karakterin mülklerini gösterir. Son konum bir mülkse sahiplik veya anahtar erişimi sürmelidir. Geçerli seçenek kalmadığında `qbx_core/config/shared.lua` içindeki `defaultSpawn` kullanılır.

## Kullanım

Her açılışta ilk geçerli konum seçilir. Listeye tıklayarak veya **↑ / ↓** ile işareti değiştirin. **Enter** ya da **Burada doğ** ile onaylayın. **Esc** veya **Geri** ile karakterlere dönün. Yeni karakterler haritayı atlayarak daire seçimine geçer.

## Karakter sistemiyle bağlantı

| Taraf | Çağrı | Sonuç |
| --- | --- | --- |
| Sunucu | `exports.akr_spawn:GetLocations(source, citizenId)` | Lisansı kontrol eder. Başarılı yanıtta `markers` listesini döndürür. |
| İstemci | `exports.akr_spawn:OpenSelector(markers, brand)` | Harita açılırsa `true` döndürür. |
| Sunucu | `exports.akr_spawn:ResolveDestination(source, citizenId, key)` | Karakter sahipliğini ve seçilen konuma erişimi yeniden doğrular. Geçerli seçimde `destination` ve `resumeEditor` döndürür. |
| İstemci | `exports.akr_spawn:Spawn(result, citizenId)` | Başarılı girişten sonra haritayı kapatıp hedefe gider. `result.created` doğruysa daire akışını başlatır. |
| İstemci | `exports.akr_spawn:CloseSelector()` | Haritayı ve NUI odağını kapatır. |

`akr_spawn:client:selected` yerel olayı seçilen `key` değerini iletir. Geri dönüldüğünde `akr_spawn:client:cancelled` çalışır. Sunucu yanıtları `ok` ve hata durumunda `error` alanlarını taşır.

Karakter kaynağı oturum kilidini, istek sınırlarını ve QBox girişini yönetir. Sunucuda oyuncunun `source` değerini kullanın. İstemciden yalnızca hedef anahtarını alın ve girişten önce `ResolveDestination` ile doğrulayın. Başarısızlıkta haritayı kapatıp karakter ekranına dönün.

## Doğrulama

[Entegrasyon testleri](https://github.com/akrturkiye/akr_multicharacter/tree/main/tests) her iki kaynağı birlikte çalıştırır. FiveM'de farklı mülklere sahip iki karakter arasında geçiş yapın. Harita işaretini, geri dönüşü, anahtar erişimi kaldırılmış son konumu ve gerçek mülke girişi kontrol edin.

## Lisans

Kod ve belgeler [MIT](LICENSE) lisanslıdır. © 2026 Bigrise Technologies. Kartal Studio V logosu (`logo.png`) bu lisansın kapsamı dışındadır.
