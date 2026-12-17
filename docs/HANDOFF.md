# Shop_app 交接

## 2026-12-17：正式版 flavor 與最低支援版本（第 I 項，`feat/production-flavor-min-version`）

- **Flavor**：`production` 的 applicationId 為 `dev.jackteng.figura`，名稱「Figura」；`sandbox` 為 `dev.jackteng.figura.sandbox`，名稱「Figura 沙盒」，可與正式版並存。沙盒 APK workflow 與 PR 驗證改為 `--flavor sandbox`（輸出 `app-sandbox-release.apk`）。
- **正式版建置**（本人執行，CI 不持有正式 keystore）：
  ```
  flutter build apk --flavor production --release \
    --dart-define=API_BASE_URL=<正式 API>/figura/api/ \
    --dart-define=APP_LINK_HOST=<網域> -PfiguraAppLinkHost=<網域>
  ```
  簽章讀取本機 `android/key.properties`（不進 Git；四個欄位都要填）。
- **最低支援版本**：所有 Dio 請求（含匯率）都帶 `X-App-Version-Code`。值以 `package_info_plus` 讀取實際安裝的 build number（尊重 `--build-number`）；讀不到時改用 `lib/core/app_version.dart`（測試確保等於 pubspec）。任何請求收到 426 `APP_UPDATE_REQUIRED`，都會顯示全畫面「請更新 App 後再使用」，冷啟動時也一樣（優先於啟動錯誤畫面）。新增套件 `package_info_plus`。API 端見 figura-api `docs/commerce-v3/APP_MIN_VERSION.md`。
- **舊版 App**（build ≤ 4）：無法顯示更新畫面；legacy-direct 關閉後，舊版直接下單會顯示一般錯誤，不會閃退。
- **注意**：每次發版都要調高 `pubspec.yaml` 的 `+N`，並同步 `appVersionCode`（測試會檢查）。
- **測試**：`test/app_version_test.dart` 5 項；`flutter test` 全部通過、`flutter analyze` 無問題。

## 2026-12-08：直接預購改走統一結帳、Google／LINE 登入、FCM 推播（`feat/v3-app-auth-push`）

- **實作者**：Codex 寫主體，額度用完後由 Claude 接手完成驗證與修正。
- **直接預購（關閉 legacy-direct 的阻擋項）**：商品頁的直接預購不再呼叫舊的 `POST preorders`。報價改用 `GET checkout/quote?...&batchId=&quantity=`，下單改用 `POST checkout`，body 加 `direct:{batchId,quantity}`，不帶 cartVersion，`expectedTotalTwd` 取報價結果。之前留下、尚未確認的舊版 `preorders` 寫入，仍由通用的 `Writes.retry()` 以原路徑、原 body 重送。測試：`test/direct_checkout_test.dart`。
- **OIDC（Google／LINE）**：
  - `lib/core/oidc.dart`、`pkce.dart`、`features/oidc_buttons.dart`。
  - PKCE：verifier 為 32 bytes 的 base64url，challenge 為 S256（43 字元，伺服器要求）。
  - 授權頁用外部瀏覽器開啟（`LaunchMode.externalApplication`）。
  - 回呼只接受 `https://<APP_LINK_HOST>/app/oidc/{google|line}/callback`，且 state 必須與送出的完全一致。
  - 授權逾時 10 分鐘；同一個 code 只交換一次。
  - UNLINKED 不會自動註冊；需要 MFA 時接到既有的驗證碼畫面；LINK 前先 reauth。
  - 待完成的授權存在 secure storage（`oidc_pending`），冷啟動時可還原。
- **FCM**：
  - `lib/core/push.dart`、`features/native_integrations.dart`、`connected_accounts.dart`。
  - 以 `--dart-define` 初始化 Firebase，不需要 google-services.json。
  - 只有 Android，且伺服器 `push/config` 的 **`fcmEnabled` 為 true** 才可用；這是 API 同輪新增的欄位，`enabled` 仍只代表 Web Push。
  - 啟用時先要求通知權限，取得 token 後 POST `push-devices`（kind FCM）；token 更新時重新註冊；登出時 best-effort DELETE 並刪除 token。
  - 通知的 `data.url` 只接受 `/shop/` 開頭的相對路徑，並對應到 App 路由。
  - 通知頻道 `figura_default` 由 MainActivity 建立。
- **build 參數**：
  - `--dart-define=APP_LINK_HOST=<網域>`（預設 figura.jackteng.dev）、`FIREBASE_API_KEY`、`FIREBASE_APP_ID`、`FIREBASE_MESSAGING_SENDER_ID`、`FIREBASE_PROJECT_ID`。
  - Gradle 屬性 `figuraAppLinkHost`（manifest 的 App Links host，預設 figura.jackteng.dev）。
  - 新增權限 `POST_NOTIFICATIONS`。
- **新增文字**：`ui842` 以後，四個 ARB 都有英日譯文。
- **驗證**：`dart format`、`flutter analyze --no-pub` 無問題；`flutter test --no-pub --timeout 60s` **291 通過、2 項 opt-in 略過**；`flutter build web --release --no-pub` 成功（Web 上推播與 App Links 停用）。
- **Codex 唯讀審查後修正（2026-12-08 晚）**：
  - P1：API 成功登入回傳的是 `LOGGED_IN`，App 原本只接受 `LOGIN`，OIDC 登入必定失敗。已改為 `LOGGED_IN`，綁定成功只接受 `LINKED`；測試改用 API 實際值。
  - LINK 流程不在冷啟動時續作：伺服器把綁定流程綁在原 session，App 重啟後 refresh 會換掉 session，callback 必定被拒；改為立即提示失敗、請重新開始。
  - FCM token 更新：
    - 先向伺服器確認目前裝置仍啟用，使用者在 App 或 Web 移除的裝置不會被自動重新註冊。
    - 先停用舊列再註冊新 token，不佔用 10 台上限。
    - 遇到其他未確認寫入時保存最新 token，之後再同步。
    - 推播裝置頁移除本機裝置時，一併清除本機註冊標記。
  - 直接預購的未確認操作重新進入結帳頁時，還原原本的數量。
  - 第二輪複核後再修正：
    - token 在任何網路呼叫前就先記錄。
    - 輪替一次只跑一個。
    - 停用舊列前先寫入標記，DELETE 回應遺失時不會被誤判為使用者移除。
    - 其他寫入解除後自動同步。
    - 未確認的直接預購以原批次與數量報價，不受目前所在頁面影響。
    - 第三輪：自動同步只在「其他寫入由未確認變為完成」時觸發一次，失敗後暫停自動重試（App 啟動或重新登入時再試），避免被拒絕的註冊無限重送；首次註冊結果未知時收到的新 token 也會記錄。
    - `flutter test` 294 通過。
  - **未修正，列為正式啟用 FCM 的阻擋條件**：離線登出時，伺服器撤銷與 Firebase 刪除 token 若都失敗，不會在之後補做（登出後已沒有可用的身分），舊帳號通知會繼續送到這支手機。需伺服器把推播裝置綁定登入 session 並在登出時停用（新 migration），見 figura-api `COMMERCE_V3_FINAL_ACTIVATION_HANDOFF.md` 第 15 節。
  - 2026-12-09 release APK 驗證：在本分支（`42cd264`）手動執行 `android-sandbox-apk.yml`（run 48198759916），verify 與 `flutter build apk --release`（沙盒示範金鑰簽章，69.0 MB）成功，artifact 保留至 2026-12-23；發布步驟 skipped，未建立 release，未在真機安裝。
  - 驗證：analyze 無問題，`flutter test` 292 通過、2 略過。
- **未驗證（需要真機與作者帳號）**：
  - Android 真機上的 App Links 自動驗證：需要網站提供 `/.well-known/assetlinks.json`，並填入簽章 SHA-256。
  - Google／LINE 實際授權往返。
  - FCM 實際送達、前景與背景通知點擊導向、Android 13 權限對話框。
  - 本機沒有 Android SDK，APK 由 CI 建置。

### FCM 輪替：Codex 最終複核修正（2026-12-08）
- 使用者移除本機裝置時遞增 forget epoch：進行中的輪替在取得裝置清單、retire DELETE 後都會核對並停止；若替代裝置已註冊完成才發現被移除，會一併 DELETE 替代裝置並清除本機紀錄。
- `registerToken` 改回傳是否實際註冊；推播在輪替中途變成不可用時保留 pending token，下次 `check()` 再註冊，不再當成功刪除。
- 只有「註冊寫入被明確拒絕」才暫停自動同步；取得清單或 retire DELETE 結果未知不暫停，其他寫入釋放時仍會自動補做。
- 汰換中的舊裝置標記（retiring marker）保留到替代裝置註冊成功才刪，使用者在輪替失敗或結束後才完成移除舊裝置，仍會被辨識並清除待註冊 token（Codex 複核第 2 輪 P2）。
- 測試：新增 4 項（皆在舊程式碼上失敗）；`flutter analyze` 0 issue，`flutter test` 298 通過、2 skip。
- 已知限制：輪替在使用者按「移除」之前就已完成，則新裝置會出現在清單上，需再移除一次。

## 2026-12-08：App 介面英日文補齊（`feat/v3-i18n-app`）

- 延續額度中斷前的修改，先核對 status／diff／log 與本機現有 `origin/main:docs/HANDOFF.md`。只修改此 worktree，依本輪指示僅本機 commit，不 push／開 PR。`git fetch origin` 因共用 Git 目錄的 `FETCH_HEAD` 寫入權限被拒，提升權限申請未能建立；未更新或合併遠端。
- **翻譯**：新增 **416 個 `ui426`–`ui841`**，涵蓋訂單與付款／退貨退款、購物車與結帳、發票、會員權益、優惠券、評價、出貨倉庫與追蹤、客服與政策助理、通知與綁定帳號、安全與隱私、搜尋／日曆及 pending 核對摘要。狀態對照表顯示時翻譯已知 UI 標籤；含資料的句型使用 `{p0}` 等完整模板，保留模擬付款、發票、配送與通知的提醒。
- **資料邊界**：新增 `ShopError.ui` 區分本機通用錯誤與伺服器原文，UI 僅翻譯明確選用的訊息。商品／款式／品牌／批次、地址與使用者輸入、交易快照、API 配送名稱、通知／評價／客服／政策正文及伺服器說明維持原文；未知且原本直接顯示的狀態碼不進 UI 字典。未更動 API 寫入值、UUID／pending 重試規則、依賴或 `pubspec.lock`。
- **ARB／生成檔**：四個 ARB 皆新增相同 416 個 key／placeholder；既有 key 值未變。zh／en／ja 各 875 個訊息 key，zh-Hant 保留原本 396 個繼承 zh 的 fallback，另明確定義全部新增 key。已依 `l10n.yaml` 執行 `flutter gen-l10n` 並提交生成檔，繁中顯示維持原句。
- **驗證**：指定 Windows SDK，無 pub get；`dart format lib test`、`flutter analyze --no-pub`（No issues found）、`flutter test --no-pub --timeout 60s` **271 通過、2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功（含 Wasm dry run）；`git diff --check` 通過。i18n 回歸涵蓋所有編號 key 的三語生成對照／placeholder、英日訂單／發票／客服畫面，以及命中字典的 API 內容、未知碼與註冊錯誤維持原文。
- **剩餘驗收**：Android／iOS 真機的英日文排版與無障礙朗讀、原生 build／簽章及實際後端內容譯文尚未驗證。Web build 只代表編譯通過，不代表正式 Web 登入或真機驗收；未操作資料庫或真實付款／物流服務。本 repo 無 CD 受保護路徑。

## 2026-12-02：V3 整合驗收（`feat/v3-integration`，基於 `feat/v3-ux`）

- **App CI**：在整合分支手動觸發 Android sandbox APK（非 main 只驗證與保存 artifact，不發布）。第一次失敗：P8 的 `model_viewer_network_security.xml` 缺 `includeSubdomains`，release lint 擋下；已明確設 `false`（只允許精確 localhost／127.0.0.1 明文）。重跑 **Verify＋Build APK＋artifact 全部成功**。
- **瀏覽器 harness**：以 debug web harness 接本機 API 跑既有 `smoke_browser.cjs`（390px）：登入、商品、加入購物車、結帳、現貨模擬付款通過；預購段落停在分頁切換（舊腳本選擇器過時），未完成。
- App 沒有直接購買入口，本輪無 App 端計價變更。
- **未完成**：Android／iOS 真機與模擬器（本機無 Android SDK）、AR、推播。

## 2026-12-02：Phase 11 App 帳號安全與個資（`feat/v3-security`，基於 `feat/v3-i18n`）

- **完成**：
  - 登入：帳號啟用雙因素驗證時改顯示驗證碼／備用碼輸入（`ShopApi.login` 回傳 challenge、新增 `loginMfa`）；登入失敗鎖定 429 顯示伺服器說明。
  - `/account/security`：MFA 啟用（顯示金鑰並可複製，App 內不產生 QR code、不加套件）、停用、重新產生備用碼（只在畫面記憶體，可複製）；登入中的裝置與撤銷；最近安全紀錄。
  - `/account/privacy`：行銷同意、個資匯出（下載請至網站）、刪除申請與取消；API 404 時顯示「未開放」。
  - 含密碼或驗證碼的請求不走可重送寫入佇列（不寫入 secure storage）；未知結果以同一 requestId 重試。
  - 59 個新字串加入繁中／英文／日文 ARB。
  - App 尚無第三方登入（P6 OIDC 未在 App 實作），所以只處理密碼登入的 MFA。
- **實作者**：Claude（Codex 額度用完）。
- **測試**：format、analyze 無問題；`flutter test` 265 通過、2 略過（新增 account_security_test 3 項；notification_center_test 因會員頁變長改為小步捲動）。
- **未驗證**：未接真後端、未在 Android／iOS 真機與 authenticator App 驗證。

## 2026-12-02：P10 App review #2／#3 修正（分支 `feat/v3-i18n`，未提交）

- #2：逐一核對 `infoCard`／`ui()`／`UiText` 呼叫，`translateTitle` 預設改為 `false`，固定 UI 標題明確選用翻譯；收件人、商品／評價／客服等 API 標題、地址、伺服器錯誤與待核對摘要保留原文。插值結果使用 `Text`，未知規格／來源／提醒／配送代碼不進字典；`ui()` 缺少 placeholder 參數時回傳完整原始模板。
- #3：設定還原失敗時清除 `_restoring`，保留原始錯誤與 stack；下次明確重試重新讀取語系及幣別，進行中及成功的 Future 仍共用快取。
- `test/i18n_test.dart` 新增 6 項回歸測試：收件人「數量 {p0}」及命中字典的商品／評價標題原文、翻譯選用及缺參數 fallback、API 錯誤、未知代碼原文、任一設定讀取首次失敗後重試成功／成功快取，以及啟動畫面「重新連線」。`work/flutter/bin/dart format lib test`、`flutter analyze --no-pub` 通過；`flutter test --no-pub --timeout 60s` **262 通過、2 項既有 opt-in live 略過**；`git diff --check` 通過。
- 開始時工作樹乾淨、HEAD `95d26c1`；已讀 review 及本機現有 `origin/main:docs/HANDOFF.md`，僅修改 figura-app。依本輪指示全程不連網、不 fetch、不 pub get、不 commit／push／開 PR；未新增相依，未操作資料庫或真機。

## 2026-12-02：Commerce V3 Phase 10（P10 App）多語系與外幣參考價（分支 `feat/v3-i18n`，未提交）

- 延續使用額度中斷前的工作樹，先檢查 status／diff／log，保留既有正確變更；HEAD `2271a1a` 已由作者加入直接相依 `intl: 0.20.3`。唯讀核對 figura-api `feat/v3-i18n` 工作樹的契約 §10、`COMMERCE_V3_I18N.md`、`I18nController` 及 `CatalogPayloads`。遵照本輪要求全程不連網、不 fetch、不 pub get、不 commit／push／開 PR；僅修改 figura-app，未操作資料庫，未改 API、帳密或 token 儲存方式。已讀本機現有 `origin/main:docs/HANDOFF.md`，遠端追蹤資訊未更新；本 repo 無 CD 受保護路徑。
- **語系與設定**：`pubspec.yaml` 只新增 Flutter `generate: true`，未改相依或 lockfile。`l10n.yaml` 以 `lib/l10n/app_zh.arb` 為繁中 template，en／ja 具有相同鍵與 placeholder；`app_zh_Hant.arb` 宣告 script locale，由產生的 `AppLocalizationsZhHant` 繼承繁中 template。App 僅開放 zh-Hant／en／ja，delegates 包含 Material／Cupertino／Widgets；未知 UI 字串保留繁中。`ui.dart` 銜接既有共用標籤與 gen-l10n accessors，插值保留資料原文。會員根頁（訪客亦可）提供系統預設／繁體中文／English／日本語；沿用 `PrivateStore`／原生安全儲存保存 `display_language`，立即重建介面及讀取內容，重啟可還原。系統語言 ja→ja、en→en、其他→zh-Hant，系統語言變更也會更新。
- **已翻譯 UI**：底部導覽與共用頁首、登入／註冊與驗證、會員選單入口、商品列表／搜尋／facet／排序、商品與預購詳情／規格／圖庫／3D／AR、商品頁評價與提醒操作、購物車、地址管理、結帳標籤／按鈕／配送／折抵／選券條件、共用載入／錯誤／空白狀態／操作按鈕。保留商品原文、主檔名稱、評價／商家回覆、訂單快照及 API notices，不因它們恰好等於 UI 字串而誤翻；原繁中配送名稱沿用 API。
- **內容語系**：既有公開 catalog GET 自動加 `locale=en|ja`，zh-Hant 不加；保留重複 query filters。本人商品詳情與最近瀏覽 GET 同樣帶 locale，交易寫入不加語系。`ContentTranslation` 防禦解析缺失／錯誤型別的 contentLocale／translatedFields，依實際顯示且非空的欄位決定缺譯提示；商品列表／詳情、主檔 facet、推薦／最近瀏覽卡片、日曆事件均涵蓋。預購批次內容若未提供譯文 metadata 也會提示。en／ja 顯示各自語言的「此內容尚未提供…版本，以下為繁體中文」；政策頁加上本頁僅提供繁中的在地化提醒。沒有自動或 AI 內容翻譯。
- **參考價**：公開 GET `mobile/catalog/exchange-rates` 不帶 Bearer，每個 App session 只讀一次，含空回應／失敗也不自動重試；失敗或無有效匯率即隱藏 selector／外幣顯示。選項只有 TWD 及 API 實際回傳且有效的 USD／JPY，`reference_currency` 沿用安全儲存；已保存但本次不可用的幣別退回 TWD 顯示。HTTP 對 twdPerUnit 保留 JSON decimal token 字串，拒絕已轉成 double 的投影。純函式 `referencePrice` 以 BigInt 十進位縮放與除法做 HALF_UP，USD 2 位／JPY 0 位，含千分位；只有顯示層使用。商品／預購列表、詳情、購物車與結帳金額旁保留 TWD 並可加參考價；API notice 保留原文，只以選用匯率的 effectiveAt 取代 `{生效時間}`。下單、購物車、折抵／報價及 pending 原 UUID/body 均仍使用原 TWD 契約，未新增外幣寫入欄位。
- **日文字型**：唯讀解析 bundled `assets/fonts/NotoSansTC.ttf` cmap（format 4／12 等）；平假名 U+3041–U+3096、片假名 U+30A1–U+30FA 及 U+30FC 共 **177／177** 有 glyph。仍以 NotoSansTC 為主字型，補 Noto Sans JP／Hiragino Sans／Yu Gothic／Meiryo／sans-serif 平台 fallback，沒有下載字型或增加套件；實際平台字形仍須真機覆驗。
- **測試與驗證**：新增 `test/i18n_test.dart` **14 項**：精確 HALF_UP 邊界／進位／負值／大整數、語系解析、ARB 鍵與 placeholder 一致、匯率 JSON 原精度及 session 單次 GET、locale query 與重複 filters／TWD body、設定切換與重啟保存、系統語言變更、缺譯／壞 metadata／空選填欄位、原文／3D notices 保留、空／失敗匯率隱藏、僅顯示可用幣別，以及 390px 英日語商品→詳情→購物車→結帳送出。`test/flutter_test_config.dart` 固定既有 fixtures 的平台預設為 zh-Hant；語系案例另行覆寫；既有 support／widget fixtures 隔離新公開匯率讀取。repo-local SDK：`flutter gen-l10n`、`dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **256 通過、2 項既有 opt-in live 略過**。
- **建置**：`flutter build web --release --no-pub` 成功，含 Wasm dry run，產物在 ignored `build/web`；`git diff --check` 通過。這是 Web 編譯驗證，未執行瀏覽器或真機視覺驗收。
- **檔案**：新增 `l10n.yaml`、`lib/l10n/` ARBs／產生的 delegates／UI adapter、`core/locale_settings.dart`／`reference_currency.dart`、`features/display_settings.dart`／`translation_notice.dart`、i18n tests／test config。接線與 UI 變更在 `app.dart`、`core/api.dart`／`providers.dart`、auth／catalog／catalog_search／catalog_specs／catalog_gallery／catalog_model／shopping／common，另有 discovery／engagement／reviews 與 finance／promotions／support 的入口／共用流程變更。
- **仍保留中文／未完成**：訂單中心與詳情、付款／退款／退貨、會員權益與明細、發票設定／發票列表、優惠活動／優惠券中心的其餘畫面、通知列表／偏好、推播裝置與綁定帳號、出貨／倉庫／追蹤、客服單、政策清單與正文、政策 AI 助理、最近瀏覽／個人化設定、發售日曆控制與日期描述、我的評價／評價編輯，以及 pending 核對對話框中的各資源摘要，尚未完整英日化（共用按鈕／入口可能已翻譯）。角色／製造商／配件／款式、預購批次名稱與其他 API 未提供譯文的內容維持原文；訂單等交易快照按契約保持原文與 TWD。未連接真後端或匯率服務，未驗證實際人工譯文、原生安全儲存設定跨重啟、Android／iOS build／真機／AR／正式簽章或上架；Web build 只驗證測試 harness 的編譯，不代表正式 Web 登入。

## 2026-12-01：P8 App review #2／#3 修正（分支 `feat/v3-3d`，未提交）

- 開始時工作樹乾淨，HEAD `82c4129` 已包含 P8 viewer；已檢查 status／log／diff，並唯讀查看本機現有 `origin/main:docs/HANDOFF.md`。遵照本輪限制未連網、未 fetch、未執行 pub get，也不 commit／push／開 PR；只修改 figura-app，pubspec.yaml／pubspec.lock 未變更。
- **Review #1 已由 API 修正**：依作者提供的結果，公開 GLB 端點現在回傳 `Access-Control-Allow-Origin: *`，不允許 credentials；App 無需為此修改。此輪未連線重新驗證 API，原生 loopback／Web origin 的實際模型與 AR 仍需裝置覆驗。
- **Review #2 Web 初始化**：加入可用 fake 測試的 `ModelViewerBootstrap`；首次開啟 3D 才檢查 WebGL2、建立 module script，使用共用載入 Future 包住腳本 load 與 `customElements.whenDefined('model-viewer')` 的 JS Promise，整個初始化上限 10 秒。成功後才呼叫 viewer builder；腳本錯誤、definition 拒絕、逾時、WebGL2 不可用／檢查拋錯均走 `onError`，顯示「此裝置無法顯示 3D 模型」。失敗清除共用初始化結果並移除 script／script listeners，允許明確重試；成功結果供後續開啟共用。
- **Review #2 原生與失敗 UI**：WebView 的 `load`／`progress` 經 JavascriptChannel 回報，Web 以限定 viewer ID 的 DOM capture listener 接收；保留既有 `error`。viewer 建立後若 20 秒沒有 load／progress 訊號就失敗；progress 重設這段無活動期限，load 取消計時，避免下載進度中被固定總時間誤判。失敗顯示「重試」，並保留 notices／授權／返回商品；重試重建 viewer，以 attempt 隔離舊 callback，離頁取消計時並移除 DOM listeners。注入 builder 保留，新增 `onLoad`／`onProgress`，初始化函式也可注入。
- **Review #3 延遲載入**：移除 `web/index.html` 的 eager module script；程式以 `document.baseURI` 解析套件 asset 相對路徑，支援 Flutter `--base-href`。仍使用內附 viewer JS，沒有新增 CDN 或相依套件；Draco／KTX2 decoder 的既有限制見原 P8 交接。
- 新增 `test/model_viewer_initialization_test.dart` **14 項** fake 測試：延遲且共用初始化、等待 definition 後才建 viewer、根目錄／子路徑 URL、script／definition／WebGL2 失敗、script／definition 10 秒逾時與成功重試、失敗不快取、原生 20 秒無訊號、progress 延展與停滯、load 取消計時、load 後 error、舊 attempt／離頁 callback 隔離。既有 product model tests 更新 fake 的載入訊號，均不建立真 WebView。
- 驗證（repo-local SDK，Windows 使用 `.bat`）：`work/flutter/bin/dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **242 通過、2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功（含 Wasm dry run），產物 index 無 eager viewer script，bundle viewer asset 仍在；`git diff --check` 通過。未驗證瀏覽器真 GLB／互動、Android／iOS build 或真機 AR。

## 2026-12-01：Commerce V3 Phase 8（P8 App）接入實際 3D／AR viewer（分支 `feat/v3-3d`，未提交）

- 延續前輪未提交的 P8 工作。作者已在沙箱外成功加入固定版本 **`model_viewer_plus: 1.10.0`，Apache-2.0**（本機 pub cache 的 README／LICENSE／實作已核對；[版本](https://pub.dev/packages/model_viewer_plus/versions/1.10.0)、[授權](https://pub.dev/packages/model_viewer_plus/license)）。保留作者產生的 pubspec.yaml／pubspec.lock；本輪未執行 pub get／pub add、未連網。`webview_flutter 4.14.1` 與 `url_launcher` 為傳遞相依，App 沒有直接 import；授權網址維持可複製純文字。
- 前輪已唯讀核對 figura-api `feat/v3-3d` 契約 §9、`ModelPayloads.PublicModel`、`ProductModelController`／`ProductModelService`。`ShopApi.modelUrl` 由可信 API base、編碼的 product/model ID 重建絕對 `mobile/catalog/products/{productId}/model/{id}`，不沿用回應來源、前綴或 query，不附 Bearer；詳情沿用公開 `catalog/products/{id}`。本輪未修改後端或操作資料庫。
- `PublicModel.fromJson` 對缺失／null／錯誤型別／未知欄位獨立退回安全預設。商品圖片維持預設；有 model 才在圖庫下方提供「3D 檢視（約 X MB）」入口（1024² bytes、1 位小數）。只有點選、開啟全螢幕時才建立實際 `ModelViewer`／WebView 並載入 GLB；保留可注入 builder，另傳商品 title 作為 `alt`。設定 `cameraControls: true`、`autoRotate: false`、`disableZoom: true`、`touchAction: TouchAction.panY`，避免 viewer 滾輪縮放攔截頁面捲動；Windows／macOS／Linux 原生桌面平台顯示不支援提示。
- `ar` 跟隨 `model.arEnabled`，模式順序為 `scene-viewer`、`webxr`、`quick-look`。只有啟用 AR 才插入 model-viewer 的中文 AR slot 按鈕「以 AR 檢視（實際尺寸）」並顯示同名 caption 與「AR 依裝置支援而定，尺寸僅供參考」。按鈕實際可用性由裝置／瀏覽器判定；目前只有 GLB，未提供獨立 USDZ，Quick Look 依 model-viewer 能力轉換。套件 README 特別提醒 iOS 16+ AR 可能不可用，不能視為已驗證相容。
- 詳情與全螢幕保留 API notices 原文（含 AI notice）、來源／attribution／licenseName；licenseUrl 僅接受有 host、無帳密／空白／控制字元的絕對 HTTP(S)。API metadata 不插入 HTML／JS。原生以 `JavascriptChannel` 轉送 model-viewer `error`，Web 以限定 viewer ID 的 DOM capture listener 回報並於離頁移除（套件 Web 使用 innerHTML，不執行 relatedJs）；builder 同步失敗或錯誤 callback 都顯示「此裝置無法顯示 3D 模型」，保留 notices、授權與返回商品，離頁後 callback 安全略過。`debugLogging: false` 關閉套件生成 HTML 的除錯輸出。
- **Android**：依兩套件 README 明定 `minSdk = 24`；主 manifest 已有 INTERNET 權限，新增 Android 11+ Scene Viewer VIEW／HTTPS `arvr.google.com` 的 `<queries>` intent。主 network security config 的 base 禁止 cleartext，只允許 localhost／127.0.0.1，供套件內建 loopback HTML／JS server 使用，未開全域 cleartext。debug 資源以同名 overlay 保留原有額外 `10.0.2.2` 開發例外，release 不包含該例外。
- **iOS**：現有最低 iOS 15 足以滿足 WebView 13+；Info.plist 只新增 ATS `NSAllowsLocalNetworking` 供 loopback server，不開 `NSAllowsArbitraryLoads`／`NSAllowsArbitraryLoadsInWebContent`。依近期 Flutter 不加入過時的 `io.flutter.embedded_views_preview`；沒有新增相機權限或原生 ARKit 整合。正式遠端 API 仍要求 HTTPS。
- **Web 與外部資源**：1.10.0 的 Web 實作移除模板中的 module script，README 要求宿主頁載入；本 App 的 web/index.html 使用套件內附 `./assets/packages/model_viewer_plus/assets/model-viewer.min.js` 及 viewport meta，沒有使用 unpkg／googleapis 的主 JS CDN。原生也從 bundle 提供該 JS。**仍非完整離線 viewer**：內附 JS 對 Draco／KTX2 壓縮模型可能按需讀取 `https://www.gstatic.com/draco/versioned/decoders/1.5.6/`、`https://www.gstatic.com/basis-universal/versioned/2021-04-15-ba1c3e4/`；本輪未搬移解碼器。公開 GLB 仍需可由裝置存取的 HTTPS 與適當 CORS（原生 WebView origin 是隨機 port 的 loopback，Web 是網站 origin）；Scene Viewer／Quick Look 另受外部服務與系統支援限制。
- `test/product_model_test.dart` 11 項涵蓋投影解析、大小與 URL 重組、無 model 隱藏入口、圖庫位置、延遲建立與只建立一次、絕對 mobile src／title／AR 傳入 fake、原文 notices／授權、AR caption 開關、同步失敗與錯誤 callback／返回／離頁 callback、授權 URL 安全。所有 widget tests 均覆寫 builder 為 fake，不建立 WebView。
- 驗證：`work/flutter/bin/dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **228 通過、2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功（含 Wasm dry run，產物包含與 cache 相同的本機 viewer JS）。Android XML／iOS plist 靜態解析及 `git diff --check` 通過。未驗證真 GLB／真後端、瀏覽器互動、Android／iOS build 或真機 AR，也未做正式簽章／商店上架。
- HEAD `37020a6`、分支 `feat/v3-3d`，已讀本機現有 `origin/main:docs/HANDOFF.md` 並核對 status／log／diff；依本輪無網路限制未 fetch，未更新遠端追蹤資料或移動分支。本 repo 無 CD 受保護路徑；依使用者指示不 commit／push／開 PR，只修改 figura-app。

## 2026-12-01：P7 App review 修正（分支 `feat/v3-ai`，未提交）

- 修正 review #1 P1：政策助理先 GET `auth/csrf`，確認回應 token 與 `XSRF-TOKEN` cookie 相符，只在 ShopApi 記憶體保存；POST `mobile/support/ai/ask` 附 `X-XSRF-TOKEN` 與該 cookie，會員另附目前 Bearer，訪客不帶 Bearer。僅明確 `403 CSRF_INVALID` 才清除驗證、重新取得並以原 question/body 重送一次；一般 403、401、429、5xx 或逾時不自動重送，也不更新 Bearer、不進 Writes 或持久化。
- 修正 review #3 P2：semantic 判斷納入 `!disabled`；收到 DISABLED 立即改用一般 `_ProductResults`，重新讀取當前關鍵字與使用者原排序，恢復排序選單及分頁。移除語意元件內固定 NEWEST 的退回重讀路徑，當次未排序的語意退回商品由一般搜尋結果取代。
- `test/ai_test.dart` 新增 7 項回歸測試，並更新既有 fixtures／預期：訪客及會員的 CSRF 配對、僅記憶體保存／不外帶其他 cookie、明確拒絕只重送一次且保留 body、逾時不重送、缺少或不匹配 cookie 不送問題、DISABLED 後排序／下拉重讀／第二頁。一般 403 亦納入既有錯誤測試。
- 驗證：`dart format lib test test_support` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **217 通過、2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功；`git diff --check` 通過。未連真後端、未跑真機。未新增套件、未改 pubspec.yaml／pubspec.lock。
- 開始時 HEAD `68a26b2`、分支正確且工作樹乾淨；已讀現有 `origin/main:docs/HANDOFF.md`、核對 status／log／diff。fetch 因 `.git/FETCH_HEAD` 寫入權限失敗，未更新分支；已核對 `git diff --stat origin/main`，本 repo 無 CD 受保護路徑。依使用者指示不 commit／push／開 PR，後端只讀未修改。

## 2026-12-01：Commerce V3 Phase 7（P7 App）本機 AI（分支 `feat/v3-ai`，未提交）

- 唯讀核對 figura-api `feat/v3-ai` 工作樹的契約 §8、`AiController` 與 `AiPublicService`；後端有尚未提交的 P7 實作，本輪未切換或修改後端。只修改 figura-app，未新增套件、未改 pubspec.yaml／pubspec.lock、未操作資料庫或員工 API。
- 商品搜尋新增預設關閉的「智慧搜尋（實驗）」；有已送出關鍵字且無篩選時，公開 GET `mobile/catalog/semantic-search?q=&limit=20`，共用原商品 tiles／詳情導向。智慧搜尋依後端順序顯示至多 20 筆、不偽造分頁；一般搜尋與原排序／分頁保留，關閉開關即還原。套用篩選仍走 `catalog/products` 與既有 facets，畫面明示一般搜尋。
- `mode=KEYWORD` 顯示「目前以關鍵字搜尋顯示結果」；`fallbackReason=DISABLED` 用非 auto-dispose provider 在本次 App session 隱藏開關（不持久化）。保留當次退回商品；後續送出搜尋走一般分頁，當頁下拉重讀也不再呼叫語意端點。延遲回應不取代已切換的搜尋畫面。
- 客服中心與會員根頁（含訪客）提供「政策助理（實驗）」入口，新增公開 `/account/support-ai`。問題 trim 後依 Unicode code point 驗證 2–500 字，POST `mobile/support/ai/ask` 僅送 `{question}`，訪客／會員皆走不帶 Bearer 的公開請求。問答不經 Writes、不持久化、不自動重送、不查訂單；只保留目前畫面的單筆結果，離頁重建後清空。此端點接收逾時設為 40 秒，以容納後端預設 25 秒 chat 與 embedding；其他 API 保留原本逾時。
- 回答、引用標題／revision／excerpt 與 API disclaimer 均以純文字顯示；點引用 slug 開既有公開 `SitePageScreen`，不使用回應中的網站 URL。`answered=false` 顯示「找不到相關政策內容」與前往客服中心（訪客先登入）的入口；429 顯示「請稍後再試」。等待回應時停用重複送出，離頁後忽略回應，不留下問題／答案歷史。
- **以圖搜圖待作者決定**：App 尚無圖片挑選套件；依本輪限制不新增套件、不實作圖片搜尋。後續需作者決定 image picker 套件與原生權限／平台整合後另行實作。員工上架草稿與營運 AI 問答不引入 App。
- 新增 `test/ai_test.dart` 15 項 widget／unit 測試，涵蓋各 KEYWORD 退回、DISABLED 跨頁 session、opt-in／關閉還原、篩選走一般搜尋、延遲回應隔離、訪客純文字回答與引用政策導向、未回答、429、2–500 字邊界、單筆 body、不保存／不重送、重複送出與離頁、客服入口及 ShopError status／uncertain。
- 驗證（repo-local `work/flutter/bin`，Windows 使用 `.bat`）：`dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **210 通過、2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功（含 Wasm dry run）。`git diff --check` 通過。未驗證真後端／本機模型品質、Android／iOS 真機、正式簽章或商店上架。
- 開始時工作樹乾淨、HEAD `459fe58`、已在 `feat/v3-ai`；已讀現有 `origin/main:docs/HANDOFF.md` 並核對 status／log／diff。fetch 因沙箱禁止寫入 `.git/FETCH_HEAD` 失敗，無法核對最新遠端，未更新分支。本 repo 無 CD 受保護路徑；依使用者指示不 commit／push／開 PR。

## 2026-12-01：Commerce V3 Phase 6 通知中心與綁定帳號（分支 `feat/v3-notify`，未提交）

- 唯讀核對 figura-api 同名分支的契約 §7、NotificationCenter／Oidc controllers、DTO 與服務。只修改 figura-app，未操作資料庫；未新增套件，pubspec.yaml／pubspec.lock 未改。
- 會員通知入口使用 `notifications/unread-count` 並顯示徽章；全部已讀改為 `notifications/read-all`，送 UUID requestId 與已載入通知最新的原始 createdAt 作為 before（保留微秒、空列表停用）。沿用 Writes 的安全 pending／owner 隔離；未知結果只由 PendingBanner 明確用原 UUID/body 核對重送，409 重新載入，ACK 後 GET 失敗只重讀。
- 通知偏好改為五種類別 × INBOX／EMAIL／PUSH；ORDER／PREORDER INBOX 固定開啟，PROMOTION 缺省全部關閉。PUT 僅送 channels 與 expectedVersion；409 重讀、須手動再操作，不自動覆寫；未知結果只讀完整管道設定與版本供核對。
- 新增登入保護的 `/account/push-devices` 與 `/account/identities`，會員頁提供入口。推播裝置只顯示遮罩末六碼、可移除，沒有註冊 token／FCM SDK；明示此 App build 尚未啟用推播，後端目前僅 mock。
- 綁定帳號顯示 provider／linked_at；確認對話框輸入密碼，先 POST `auth/reauth` 才 DELETE `identities/{provider}`，409 顯示「至少保留一種登入方式」並重讀。密碼僅存在表單／請求，立即清除，不經 Writes 或持久儲存；再驗證期間顧客變更會阻止解除。裝置移除／解除綁定的未知結果保存安全 DELETE body，只重讀清單核對；ACK 後不重送。
- **App OIDC 尚未實作**：目前無 package:crypto（PKCE S256）、url_launcher 或 deep-link handler，因此沒有第三方登入／綁定按鈕。後續需作者決定 crypto + url_launcher + app links 整合，以受控、含 package lock 的變更處理套件／原生回呼設定，再驗證 PKCE、state 與平台回呼；不可把目前的帳號清單／解除功能視為 OIDC 登入完成。
- 新增 `test/notification_center_test.dart` 純邏輯與 widget 測試，並更新既有通知偏好／會員入口 fixtures。涵蓋 cutoff／原 UUID 重建核對、409、ACK 後 GET 失敗、管道鎖定／預設、機密遮罩、再驗證與確認／取消／失敗、顧客隔離、未知解除核對及訪客路由保護。
- 驗證：`work/flutter/bin/dart format lib test` 通過；`flutter analyze --no-pub` 無問題；`flutter test --no-pub --timeout 60s` **194 通過，2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功。未驗證真後端、真實推播／OIDC、Android／iOS 真機或商店上架。
- 開始時工作樹乾淨、HEAD `615b0aa`、分支正確，已讀現有 `origin/main:docs/HANDOFF.md` 並核對 status／log／diff；fetch 因沙箱禁止寫入 `.git/FETCH_HEAD` 失敗，無法核對最新遠端，未更新分支。依使用者指示不 commit／push／開 PR。

## 2026-12-01：Commerce V3 Phase 5 顧客評價、推薦、瀏覽與日曆（分支 `feat/v3-reviews`，未提交）

- 從上次中斷留下的未追蹤 `lib/features/reviews.dart` 繼續。唯讀使用 `git show feat/v3-reviews:...` 核對 figura-api 的 Review／Discovery／Catalog controllers、ReviewPayloads、Review／Calendar／Recommendation services、契約 §6 與 V40 權限；後端工作目錄目前為 `feat/v3-notify`，未切換或修改。只改 figura-app，未操作資料庫，未引入員工 API，pubspec.yaml／pubspec.lock 未改。
- `reviews.dart`：商品評分摘要與各星數、20 筆一頁的公開評價、遮罩姓名、已購買、server demoLabel、商家回覆與最多三張公開圖片（以可信 API base URL 重組、不附 Bearer）。沒有評價只顯示「尚無評價」。公開列表沒有 enabled 欄位，無法分辨 gate 關閉與尚無公開評價，空列表採中性「評價功能尚未開放」；寫入 404 也顯示此狀態。
- 登入後可投有幫助／撤回、檢舉、從商品進入撰寫／編輯／刪除本人評價；會員入口 `/account/reviews` 列本人狀態，編輯路由重新核對公開商品與本人評價。AI_CONCEPT 不提供評價表單，直接進入編輯路由也擋下；DELETED 墓碑不可重新建立。文字表單依 DTO 驗證 1–5 星、標題 60 字、內文 10–2000 字，編輯保留已有圖片。repo 沒有圖片挑選功能，本次不新增套件，圖片上傳列入 PROGRESS 待辦。
- 評價寫入僅送 requestId／expectedVersion 與 DTO 允許欄位，沿用 `Writes` 安全 pending／owner 隔離；未知結果只由 PendingBanner 明確使用原 UUID/body 核對重送，不自動重送。409 重讀最新資料並保留手動操作；ACK 後讀取失敗僅重讀。
- `discovery.dart`：商品詳情推薦帶 server reason，全部走公開 catalog。商品 GET 成功後才另啟動 Bearer personalization GET，enabled=true 且同一登入顧客、無 pending／busy 才 POST browsing/{id}；訪客、停用、顧客變更或失敗均靜默略過，不排程重試。會員 `/account/browsing` 顯示最近瀏覽、全部清除及個人化開關，關閉即由後端清除紀錄；PUT 僅送 `{enabled}`，未知結果只重讀設定／紀錄核對，不重送。
- 現貨／預購目錄新增公開 `/calendar` 入口；依月讀公開 calendar，保留 monthOnly「日期未定」、台北截止時間與到貨「預估」。區間結束日依 API exclusive end 減一天，跨月區間歸入目前查看月份並保留完整日期。App 不提供 ICS 下載。
- 新增 `test/reviews_test.dart`／`test/discovery_test.dart` 共 27 項測試，涵蓋投影解析、Unicode 遮罩、零評價、demo／商家隱私／圖片 URL、票／檢舉 DTO、AI、建立／編輯／刪除、404／409、未知結果重建原 body、ACK 後 GET 失敗、瀏覽時序／停用／失敗／登入隔離、個人化核對、推薦導向、日曆精度與入口。既有商品／圖庫／收藏測試補齊新增公開端點 fake 回應。
- 驗證：repo-local `dart format lib test test_support`、`flutter analyze --no-pub` 無問題；`flutter test --no-pub --timeout 60s` **171 通過，2 項既有 opt-in live 略過**；`flutter build web --release --no-pub` 成功。未驗證真後端、Android／iOS 真機、正式簽章或商店上架。
- 已讀現有 `origin/main:docs/HANDOFF.md` 並核對 status／log／diff；HEAD `177f9aa`，疊在 P9。fetch 因 `.git/FETCH_HEAD` 權限被拒，無法核對最新遠端，未更新分支。已核對 `git diff --stat origin/main`，本 repo 無 CD 受保護路徑；依使用者指示不 commit／push／開 PR。

## 2026-11-30：Commerce V3 Phase 9 顧客發票（分支 `feat/v3-finance`，未提交）

- 唯讀核對 figura-api `COMMERCE_V3_API_CONTRACT.md` §3.2、`FinancePayloads.Profile`、`FinanceController`、`InvoiceService` 與 `InvoiceRules`。只修改 figura-app；未新增相依、未操作資料庫、員工功能仍僅 Web。
- `lib/features/finance.dart` 新增登入保護的 `/account/invoice-profile` 與 `/account/invoices`，會員主頁、會員權益中心提供兩個入口，購物車／直接預購結帳提供發票設定入口。只呼叫 Bearer `mobile/customer/invoice-profile` GET／PUT 與 `mobile/customer/invoices` GET。
- 設定表單支援 PERSONAL／COMPANY／DONATION、NONE／MOBILE／CITIZEN／MEMBER。提示及檢查與 server 一致：手機條碼字元與長度、自然人憑證格式、本人會員載具、統編擴充檢查碼（可被 5 整除及第 7 碼為 7 特例）、公司抬頭必填／120 字、捐贈碼 3–7 位數字。切換類型清除不相容資料，公司／捐贈不混用載具。PUT 帶讀取版本 `expectedVersion`（新設定為 0），不帶 requestId 或 owner；409 重讀最新設定，須核對後手動儲存。
- 設定寫入沿用 `Writes` 安全儲存與顧客隔離，不可重送。未知結果保留原 body 並鎖定輸入／新寫入；`PendingBanner` 只重讀本人發票設定，顯示完整設定與版本供核對後解除。ACK 後 GET 失敗只有重讀。發票列表顯示每張「模擬」徽章、「非政府核發電子發票」說明、號碼、現貨／預購訂單、開立／作廢時間、狀態、含稅金額、稅額、累計及逐筆模擬折讓；資料與金額均取自 API。
- 新增 `test/finance_test.dart` 17 項 widget 測試，涵蓋驗證提示、統編檢查碼、型別切換、完整 PUT body／expectedVersion／Bearer、409 重讀與新版本手動送出、未知結果重建核對不重送、ACK 後 GET 失敗、列表／折讓／模擬標記／作廢／空白與失敗重讀、會員／權益／結帳入口與訪客保護。既有 `unified_cart_test.dart` 改為先捲動到建立訂單按鈕，以容納新增發票區塊。
- 驗證：指定 `dart format lib test test_support` 通過；`flutter analyze --no-pub` 無問題；`flutter test --no-pub --timeout 60s` **144 通過、2 項既有 opt-in live 略過**。Web release build 結果待核對。未驗證真後端、真機、原生正式簽章或商店上架。
- 開始時工作樹乾淨、HEAD `34e46be`、分支正確；已讀本機與現有 `origin/main:docs/HANDOFF.md` 並核對 status／log／diff。fetch 因沙箱禁止寫入 `.git/FETCH_HEAD` 失敗，無法核對最新遠端，未更新分支。已核對 `git diff --stat origin/main`，本 repo 無 CD 受保護路徑。依使用者指示不 commit／push／開 PR。

## 2026-11-30：Commerce V3 Phase 2 顧客會員權益（分支 `feat/v3-loyalty`，未提交）

- 依 figura-api `docs/commerce-v3/COMMERCE_V3_API_CONTRACT.md` §2、`LoyaltyService` Summary／TierView／Entry／Tender、`LoyaltyController` 與 `CheckoutPayloads` 實作。僅修改 figura-app、繁體中文 UI、未新增相依套件；員工功能留在 Web，未操作資料庫。
- 購物車結帳新增點數／購物金輸入、餘額、全部使用與更新報價。GET query 帶 `pointsToUse`／`creditToUse`；輸入變更後先更新報價才能下單。POST 使用報價的 `pointsTwd`／`creditTwd`，不使用輸入的未裁減數值。各子單與金額確認顯示點數／購物金折抵；訂金制僅折尾款。未知結果維持原 requestId／body，重建後鎖定輸入、顯示原操作折抵；409 只重讀報價，不自動下單。
- 會員頁新增登入保護的 `/account/loyalty`「會員權益中心」：等級、近 365 天消費、下一級差額與進度、效期／回饋／權益；點數、30 天內到期提醒與最近到期日、購物金。帳戶明細依 POINTS／CREDIT 分頁查詢，每頁 20 筆，API 回傳純陣列，滿頁才提供下一頁；切換帳戶重設頁碼，顯示異動類型、餘額、剩餘點數、到期日及備註。
- 生日只能設定一次，依 `birthdayEditable` 與既有生日停用輸入／按鈕；推薦碼可產生／顯示／複製，依 `referralAvailable` 開放填碼並正規化。這些 API 沒有 requestId，沿用 `Writes.run` 的不可重送 pending 與原生安全儲存／owner 隔離；未知結果只由 PendingBanner 重讀 loyalty 核對後解除，絕不自動重送。ACK 後讀取失敗只重讀。功能關閉時顯示說明並停用推薦碼產生／套用。
- 有折抵的現貨／預購訂單另讀本人 `order-tenders/{STOCK|PREORDER}/{id}`，顯示點數／購物金及歸還狀態；明細失敗獨立重讀，不影響訂單金額與其他內容。
- 新增 `test/loyalty_test.dart` 13 項 widget 測試：報價 query 與裁減後下單、原 requestId／body 重建核對、全部使用／輸入驗證／409、會員入口／等級／餘額／到期／明細分頁、生日一次性及未知結果、推薦碼產生複製／套用／驗證／衝突／未知結果／ACK 後 GET 失敗、功能關閉與訪客保護、現貨／預購折抵明細失敗重讀。既有促銷 fixture 補上 order-tenders 空陣列。
- 驗證（repo 內 `work/flutter`）：`dart format lib test test_support` 通過；`flutter analyze --no-pub` 無問題；`flutter test --no-pub --timeout 60s` 127 通過、2 項既有 opt-in live 略過；`flutter build web --release --no-pub` 成功。未驗證真後端、真機、原生正式簽章或商店上架。
- 開始時工作樹乾淨、HEAD `949b856`、分支正確；已讀本機與現有 `origin/main:docs/HANDOFF.md` 並核對 status／log／diff。fetch 因沙箱禁止寫入 `.git/FETCH_HEAD` 失敗，無法確認最新遠端，未更新分支。已核對 `git diff --stat origin/main`，本 repo 無 CD 受保護路徑。依使用者指示不 commit／push／開 PR。

## 2026-11-30：Commerce V3 Phase 1 顧客優惠（分支 `feat/v3-promotions`，未提交）

- 依 figura-api `docs/commerce-v3/COMMERCE_V3_API_CONTRACT.md` §1、`PromotionPayloads`／`CheckoutPayloads` 與 `OrderDiscount` 回應實作，僅修改 figura-app。全部 UI 為繁體中文；未新增 pub 相依，未實作員工功能，未操作資料庫。
- 購物車結帳支援各最多 3 個優惠碼與會員券。優惠碼驗證格式、去除前後空白並轉大寫、防重複；會員券選擇器每次從 Bearer `mobile/customer/coupons` 重讀，只提供 `usable` 券。增刪選擇使用重複的 `couponCodes`／`couponIds` query 重新報價，下單帶相同陣列。已套用活動、商品／運費折抵、未套用原因、各子單折抵、合計與訂金／尾款金額均取自伺服器；不在 App 試算優惠。下單 409 只重讀含原選擇的報價，不自動重送。
- 會員頁新增 `/account/coupons` 優惠券中心：可使用／已使用／已過期／領券中心。保留中與撤銷券另顯示明確狀態；領券後更新會員券與活動資料。領券 POST 使用 UUID `requestId`、`Writes.run(replayable: true)` 與既有原生安全儲存／owner 隔離。結果未知由 `PendingBanner` 明確以原 body 核對；核對 409 顯示後端原因並重讀。ACK 後 GET 失敗只重讀。
- 現貨／預購目錄新增公開「優惠活動」入口，`/promotions` 使用不帶 Bearer 的 `catalog/promotions`。會員優惠券路由仍需登入。直接預購詳情與結帳顯示「優惠僅適用於購物車結帳」；目前 App 沒有獨立現貨直接購買畫面，後續直接下單優惠支援列入 `docs/PROGRESS.md`。
- 現貨／預購訂單詳情在 `discountTwd > 0` 時顯示優惠折抵，另讀本人 `order-discounts/{STOCK|PREORDER}/{id}` 顯示活動、碼、商品／運費分攤及回沖狀態。商品名稱／款式對照訂單快照；明細讀取失敗保留訂單金額並可獨立重讀。
- 新增 `test/promotions_test.dart` **16 項 widget 測試**：優惠碼／券重複 query 與下單 body、伺服器金額與各組折扣、格式／重複／數量限制、拒絕原因、選券取消、領券與結帳未知結果重建後原 UUID/body 核對、初次與核對 409、ACK 後讀取失敗、券狀態分頁、會員／公開入口及 Bearer 隔離、現貨／預購分攤與明細重讀、直接預購提示。
- 驗證（repo 內 `work/flutter`）：`dart format lib test test_support` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **114 通過、2 項既有 opt-in live 略過**。`flutter build web --release --no-pub` 成功。未執行真後端、真機、正式簽章或商店上架驗證。
- 開始時工作樹乾淨、HEAD `8029a7d`、分支正確；已讀本機與本機遠端追蹤版 `origin/main:docs/HANDOFF.md` 並核對 status/log/diff。`git fetch origin` 因 `.git/FETCH_HEAD` 寫入被拒失敗，因此無法確認遠端最新狀態，未更新分支。已核對 `git diff --stat origin/main`，本 repo 無 CD 受保護路徑。依使用者指示不 commit／push／開 PR，由 reviewer 提交。

## 2026-11-30：商品詳情圖庫與文字對齊（分支 `feat/product-gallery`，PR 未合併）

- 實作由本機 Codex 完成（workspace-write），Claude 審查 diff、修正 Codex 唯讀複核的問題並代為 commit／push／開 PR。
- 商品詳情新增 `ProductGallery`（`lib/features/catalog_gallery.dart`）：公開 GET `catalog/products/{id}/image`，依 position 排序、初選 primary（沒有則第一張）；PageView 左右滑動、縮圖選取、用途中文與「第 n／N 張」；單張時隱藏縮圖與頁數。點圖開全螢幕，InteractiveViewer 雙指縮放、左右切換、「關閉」。列表縮圖 `ProductImage(size: 96)` 未改。
- 圖片 URL 一律經 `ShopApi.galleryImageUrl` 由 baseUrl 與編碼後 ID 重組（主圖共用），不使用回應 url、不帶 Bearer；無障礙標籤優先用 alt。圖庫錯誤或空陣列退回主圖（錯誤時加提示），商品頁其他內容不受影響。
- AI 標示：商品為 AI_CONCEPT、任一圖庫圖片或主圖 alt 含 `AI\s*生成` 時顯示「AI 生成示意圖，非實物攝影；此圖組不代表可操作的 3D 模型。」，原「AI 虛構展示商品」Chip 保留。
- Codex 唯讀複核後修正：縮放狀態改由 TransformationController 監聽（慣性動畫後也能解除翻頁鎖定）；系統返回鍵／手勢關閉全螢幕也同步回目前圖片；退回主圖時也檢查主圖 alt 的 AI 標示；結帳頁「各自付款與出貨」改為「各自付款，依所選寄送方式出貨」，一起寄時現貨群組顯示「付款後等預購到齊一起寄出」；「目前採整筆付款的模擬流程」改為說明訂金制。
- 測試：新增 `test/product_gallery_test.dart` 12 項（排序／初選、無 primary、滑動與縮圖、全螢幕縮放與關閉、返回鍵同步、控制器縮回解鎖、AI alt／概念商品／主圖 alt、錯誤與空陣列退回、單張、URL 重組無 Bearer）；`engagement_test.dart` 更新公開圖庫請求預期。
- 驗證（repo 內 `work/flutter`）：`dart format lib test test_support` 無變更；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **98 通過、2 項既有 opt-in live 略過**。未跑真機或真後端。未改 pubspec.yaml／pubspec.lock。
- APK：main 的 run 45816874935（11/26）在 Verify 35 秒時被取消、非失敗；11/30 已在 main 手動重跑 run 46344099199 成功，`sandbox-latest` 已更新為 `978fd21`（Commerce V2）。本 PR 合併後 push 到 main 會自動再建置發布含圖庫的版本。

## 2026-11-25：Commerce V2 App 總結（分支 `feat/commerce-v2-specs`，未合併）

- 依 API 契約（CATALOG_SEARCH_API、ENGAGEMENT_API、WAREHOUSE_API、SUPPORT_API）完成 Phase 1–6 顧客功能；員工功能（Phase 7）只在 Web。各階段細節見下方四段。
- 實作由本機 Codex 完成；Claude 逐段審查 diff、補上 facets 帶 availability 的契約變更、代為 commit（Codex 沙箱無法建立 `.git/index.lock`），並在本機重跑：`flutter analyze --no-pub` 無問題、`flutter test --no-pub` **86 通過／2 項既有 live 略過**。
- 未改 `pubspec.yaml` 相依；購物車、結帳、付款流程未改。
- **未驗證**：真機（Android／iOS）、連真後端整合。需在 API V25–V30 受控切換上線後再合併本分支。

## 2026-11-25：Commerce V2 客服中心、物流追蹤與政策頁

分支 `feat/commerce-v2-specs`，依據 figura-api `docs/SUPPORT_API.md`（V29），唯讀核對 SupportController／SupportService／TrackingService DTO。僅修改 figura-app；未新增套件，未變更購物車、結帳或付款流程，未操作資料庫。

- `lib/features/support.dart` 新增本人客服單分頁清單、八種類別與四種狀態中文、建立表單及對話詳情。從既有 Bearer `order-center` 分頁挑選一張本人現貨／預購訂單，僅帶對應 `orderId`／`preorderOrderId`；找不到或讀取失敗可不關聯。主旨最多 120、內容／回覆最多 4000 字，必填檢查後以 UUID `requestId` 建立／回覆；客服訊息顯示 API `staffUsername`。CLOSED 隱藏回覆框並提供建立新單入口。
- 客服寫入沿用 `Writes.run(... replayable: true)`、原生安全儲存與 owner 隔離；未知結果保留原 UUID/body，暫停新寫入，只由 `PendingBanner` 明確核對重送。ACK 後以 `current.ticket.id` 導向詳情；回覆 ACK 後清空輸入並重讀，讀取失敗只重讀。核對重送成功導向本人客服單，重送回覆 409 也會觸發 revision 重讀（例如已結案）。`common.dart` 補上重讀 future 的錯誤接管，避免快速失敗在 FutureBuilder 訂閱前成為未處理錯誤，畫面仍顯示原錯誤及重新讀取。
- `shipments.dart` 的 SHIPPED／DELIVERED 卡片新增物流追蹤入口，GET `mobile/customer/shipments/{id}/tracking` 顯示事件時間軸、六種事件中文、物流商與貨件號；`testCarrier=true` 明確標示「測試物流，非真實物流資訊」。不合成任何追蹤事件。
- 會員頁新增客服入口及訪客可看的「政策與說明」，訪客保留原本登入表單。`api.dart` 新增不帶 Bearer 的 `publicPageGet`，直接 GET `site-pages`／`site-pages/{slug}`（不加 catalog 前綴）；政策與會員根頁為公開路由，其他會員功能維持登入保護。未發布只顯示標題與「條款審核中」，即使回應意外帶 body 也不顯示；已發布以純文字保留換行，不捏造政策內容。
- `test/support_test.dart` 新增 **15 項 widget 測試**：現貨／預購關聯建立 body／類別／Bearer／UUID、必填及訂單讀取失敗不關聯、CLOSED 與客服姓名、回覆 body 與 ACK 後 GET 失敗只重讀、建立與回覆未知結果重建後由 PendingBanner 原 body 核對、pending 回覆 409 重讀結案、六種物流中文與測試標示、出貨狀態入口、會員與訪客公開政策無 Bearer／未發布內容隔離、已發布純文字換行、訪客入口與客服登入保護、會員入口與全部客服狀態。
- 驗證：`work/flutter/bin/dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **86 通過、2 項既有 opt-in live 測試略過**；`flutter build web --release --no-pub` 成功。未執行真後端、真機、Android 或 iOS 驗證。
- 開始時工作樹乾淨，HEAD `93b06d7`、分支正確；已讀本機與 `origin/main:docs/HANDOFF.md` 並核對 status/log/diff。`git fetch origin` 因 `.git/FETCH_HEAD` 寫入被拒失敗，無法確認遠端最新狀態，未更新分支。已核對 `git diff --stat origin/main`，本 repo 無 CD 受保護路徑。本輪依指示不 push、不開 PR；已嘗試本機 commit，`git add` 因無法建立 `.git/index.lock`（Permission denied）失敗，**未完成 commit，八個檔案的變更保留於工作樹**。預定訊息 `feat: add customer support tracking and policy pages`，末行 `Co-Authored-By: Codex`。

## 2026-11-25：Commerce V2 我的出貨與私人倉庫

分支 `feat/commerce-v2-specs`，依據 figura-api `docs/WAREHOUSE_API.md`（V28），並唯讀核對後端 Shipment／Warehouse DTO 與等待原因。僅修改 figura-app；未新增套件，未變更購物車、結帳或付款流程，未操作任何資料庫。

- `lib/features/auth.dart` 會員頁新增「我的出貨」，`lib/app.dart` 新增 `/account/shipments` 受登入保護路由。`lib/features/shipments.dart` 透過既有 Bearer `request` 讀取 `shipments?page&pageSize=20`；捲動分頁、防重複載入、失敗手動重試、下拉重讀及忽略過期回應。卡片顯示 API 狀態、WAITING 五種原因、配送方式、運費、商品金額與現貨／預購訂單；暫存期限轉為台北日期「暫存至 yyyy/MM/dd」，天數取自 API `storageDays`，註明測試設定與暫存期間不出貨。
- `canHold`／`canRelease` 控制暫存／取消暫存按鈕，POST `shipments/{id}/hold|release` 送原顯示版本與 UUID。僅 `mergeable` 可勾選，支援跨分頁選取 2–10 張，不可選者顯示 `blockedReason`；合併確認說明只改寄送、不改訂單金額與付款、差額待審且不自動退款，以及同配送／收件資料與最早暫存期限規則。POST `shipments/merge` 送各張 `id`／`expectedVersion`，有 `adjustment` 時顯示 `creditTwd` 與審核狀態。
- 沿用 `Writes.run`、安全儲存與 owner 隔離，這三種 requestId 冪等操作標為 `replayable`。未知結果保留原 UUID/body，只由既有 `PendingBanner` 明確核對／重試；新寫入暫停。`lib/core/api.dart` 僅補出貨核對重送遇 409 的 revision 通知；出貨頁監聽 revision，讓保留狀態的導覽頁面也會重讀。初次寫入與 pending 重送的 409 都提示「出貨單已變更」並重讀，清掉舊勾選版本。ACK 後讀取失敗只提供重讀，不恢復寫入；PendingBanner 合併核對成功也顯示運費差額。
- 新增 `test/shipments_test.dart` **20 項 widget 測試**（Adapter／response）：會員入口、暫存日期與時區、配送／金額／內含訂單與不可選原因、WAITING 原因及全部狀態、暫存／取消暫存路徑與版本／Bearer／UUID、合併至少兩張／取消確認／正確 body／差額、初次與 pending 重送 409 重讀版本、未知結果重建後保留原 body 並核對、ACK 後 GET 失敗只重讀、分頁防重複／失敗重試／末頁停止。
- 驗證：`work/flutter/bin/dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **71 通過、2 項既有 opt-in live 測試略過**；`flutter build web --release --no-pub` 成功。未跑真後端、真機、Android 或 iOS 驗證；運費差額沒有實際退款，物流仍為既有模擬服務。
- 開始時工作樹乾淨、HEAD `ca0b018`、分支正確；已讀本機與 `origin/main:docs/HANDOFF.md`、核對 status/log/diff。`git fetch origin` 因 `.git/FETCH_HEAD` 寫入被拒失敗，無法確認遠端最新狀態，未更新 main。本輪依指示不 push、不開 PR；`git add` 因無法建立 `.git/index.lock`（Permission denied）失敗，因此 **尚未完成本機 commit**，變更保留於工作樹。預定 commit 訊息為 `feat: add customer shipments and warehouse storage`，訊息末行 `Co-Authored-By: Codex`。

## 2026-11-25：Commerce V2 收藏、商品提醒與通知

分支 `feat/commerce-v2-specs`，依據 figura-api `docs/ENGAGEMENT_API.md`（V27）。只修改 figura-app；未新增套件或變更購物車／結帳／訂單流程，figura-api 與 figura-web 未修改。

- `lib/features/engagement.dart` 沿用 `RequestView`、`infoCard`、`WriteButton` 與既有 Bearer `request`：商品詳情登入後讀 `favorites/ids` 與 `product-alerts`，愛心 PUT／DELETE、顯示已訂閱種類、bottom sheet 勾選四種提醒後 PUT 整組（空陣列取消）。訪客顯示「登入後才能收藏」與前往登入，不儲存訪客收藏。
- 會員頁新增「我的收藏」、「通知設定」、「通知（API unread 則未讀）」；收藏／通知列表每頁 20 筆、捲動載入、阻擋重複載入、失敗顯示重試、可下拉重讀。收藏顯示 API 價格與可售狀態、移除及進商品頁；未提供價格時顯示待確認。通知未讀標題加粗、單筆與全部標已讀，收到 ACK 後依 productId／orderId／preorderOrderId 進既有詳情；無目標只更新已讀。
- 通知偏好三個開關每次送完整布林欄位與 `expectedVersion`；409 顯示「設定已在其他裝置變更」並重讀；顯示 Email 驗證與測試環境不實際寄信說明，註明偏好只控制 Email、站內通知保留。新功能寫入沿用 `Writes` 安全儲存與未完成操作隔離；不盲目重送未知結果，`PendingBanner` 針對新資源讀取目前伺服器資料供核對。ACK 後讀取失敗僅提供重讀。
- 新增 `test/engagement_test.dart` **14 項 widget 測試**，沿用 `test/api_test.dart` 的 Adapter／response，涵蓋愛心方法與路徑／Bearer、訪客提示與登入導向、提醒整組替換與清空、偏好 409 重新讀取版本與未知結果保留、收藏捲動分頁／失敗重試／移除／商品導向、通知單筆與全部已讀／字重／三種目標導向／分頁／失敗重試、會員未讀數入口。
- 驗證：repo 內 `work/flutter` 的 `dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **51 通過、2 項既有 opt-in live 測試略過**；`flutter build web --release --no-pub` 成功。未連線資料庫，未執行真後端通知掃描／Email／真機／Android／iOS 驗證；Email 是否實際啟用由伺服器 `emailDeliveryActive` 決定。
- 本次依指示只做本機 commit（訊息結尾 `Co-Authored-By: Codex`），不 push、不開 PR。開始時工作樹乾淨、HEAD `bea7f40`，已讀本機 `origin/main:docs/HANDOFF.md` 並核對 status/log/diff。`git fetch origin` 因 `.git/FETCH_HEAD` 寫入被拒失敗，`git ls-remote` 亦無法連線 GitHub 443；無法確認遠端最新狀態，未更新 main。

## 2026-11-25：Commerce V2 商品規格與後端搜尋

分支 `feat/commerce-v2-specs`，依據 figura-api `docs/CATALOG_SEARCH_API.md`（V25／V26）。僅修改 figura-app；未新增套件、未變更購物車／結帳／訂單寫入。

- 商品詳情沿用 `RequestView`／`infoCard`，新增「商品規格」表格，只顯示有值欄位，翻譯比例／材質／類型／版本代碼，配件逐項列出；`AI_CONCEPT` 顯示「AI 虛構展示商品」，概念材質只列於「設定材質（概念）」，不混入真實材質。商品詳情與列表顯示 API 可售狀態、預購截止與到貨區間；列表價格使用 `minPriceTwd`。
- 「現貨」分頁改用公開 `catalog/products` 後端搜尋：送出才套用 q、五種排序／有關鍵字時可選相關度、bottom sheet 多值篩選與限定／整數價格區間。`catalog/facets` 隨 q 與草稿條件重讀選項及筆數（依契約排除 availability、sort、分頁）；取消不套用，清除同時清空價格。每頁 20 筆，捲動載入後續頁、顯示總筆數與失敗重試；條件切換回第 1 頁及頂端，阻擋重複／超過末頁請求，忽略舊條件延遲回應。預購分頁保留原本流程。
- 新增 `test/catalog_search_test.dart` 10 項 widget 測試，沿用 `Adapter`／`response`：有值規格及代碼翻譯、概念材質隔離與預購時程、舊商品缺規格、送出搜尋／相關度、多值篩選與 facets 契約、完整條件第 2 頁、連續捲動不重複載入、條件重設、延遲回應隔離、價格驗證／取消、清除價格、三種狀態標示（部分情境合併於同一測試）。
- 本機 Windows／repo 內 `work/flutter`：`dart format lib test` 通過；`flutter analyze --no-pub` **No issues found**；`flutter test --no-pub --timeout 60s` **37 通過、2 項既有 opt-in live 測試略過**；`flutter build web --release --no-pub` 成功。網路限制使一般依賴解析停滯，使用既有快取，未變更 `pubspec.yaml`／lock。未連線資料庫、未執行真後端／真機／Android／iOS 驗證。
- 依本次指示只做本機 commit，不 push、不開 PR。開始時工作樹乾淨，HEAD 與本機 `origin/main` 同為 `0d518b2`；已讀本機遠端追蹤版交接。`git fetch origin` 因既有 `.git/FETCH_HEAD` 寫入被拒失敗，另以 `ls-remote` 核對時 GitHub 443 無法連線，因此無法確認遠端最新狀態；未更新 main。


## 2026-11-18：Phase 5 配送

分支 `feat/shipping`。需要後端 V23。結帳（購物車）可選宅配／超商取貨（測試門市）、分開寄／一起寄，切換時重新向伺服器報價，送出帶配送欄位；訂單詳情新增「配送」卡（方式、狀態、門市或地址、包裹運費、合併寄送、測試貨件號）。`flutter analyze` 無問題、`flutter test` 27 通過（2 項 live 略過）；`unified_cart_test` 涵蓋超商＋一起寄，`preorder_deposit_test` 涵蓋配送卡。

## 2026-11-18：Phase 4 預購訂金／尾款、延期

分支 `feat/preorder-deposit`。需要後端 V22。批次頁顯示付款方式；直接預購與統一結帳顯示訂金／尾款；預購詳情新增「訂金與尾款」卡、到貨時程異動、付款按鈕標示訂金或尾款與金額（金額由伺服器決定）；訂單列表待付尾款提示（已退款不提示）。`test/preorder_deposit_test.dart`；`flutter analyze` 無問題、`flutter test` 27 通過（2 項 live 略過）。

## 2026-11-18：Phase 3 統一購物車與結帳

分支 `feat/unified-cart`（疊在 `feat/order-center` 上）。需要後端 `feat/unified-cart`（V21）。

- 預購批次頁新增「加入購物車」（登入後），保留「直接預購下單」。
- 購物車分現貨與預購兩區（預購可增減／移除、顯示批次、預估到貨與剩餘名額），合計使用 `totalTwd`，`checkoutReady` 才能結帳。
- 結帳（`/checkout/stock` 路由沿用）改讀 `checkout/quote` 分組顯示，下單 `POST /mobile/customer/checkout`（`expectedTotalTwd`），一張訂單到詳情、多張到訂單中心；未確認操作重試也處理多張回應；購物車寫入的核對清單包含預購。
- 測試：`test/unified_cart_test.dart`（混合購物車、分組、送出內容不含舊欄位、多張導向訂單中心、不呼叫舊下單 API）；`flutter analyze` 無問題、`flutter test` 26 通過（2 項 live 預設略過）；live socket（本機後端、私有可拋棄 fixture `work/live-fixture-p3.json`）2 項通過，含真實統一結帳。

## 2026-11-18：Phase 2 統一訂單中心

分支 `feat/order-center`（疊在 `feat/contact-only-login` 上），需要後端 `feat/order-center`。

- 「訂單」分頁改用 `order-center`：全部／現貨／預購切換、狀態與排序下拉，伺服器端分頁；卡片顯示「現貨訂單／預購訂單 · 階段」、標題、件數、金額、付款期限、預計到貨。點選仍進原本的現貨／預購詳情（付款、取消不變）。
- 測試：`flutter analyze` 0 issue、`flutter test` 25 通過（新增 `order_center_test.dart`）；live 測試對本機後端通過（新增 order-center 檢查）；`smoke_browser.cjs` 改用新標題格式（未實跑）。

## 2026-11-18：配合後端「只用手機＋Email」（contact-only-login）

分支 `feat/contact-only-login`，需與 figura-api `feat/contact-only-login`（jackteng-dev/figura-api#10）一起上線；**App 先上或同時上**，否則舊版 App 註冊與修改暱稱會失敗。

- **註冊**：手機＋Email＋密碼（移除帳號名稱與顯示名稱）；註冊後以 Email 自動登入。400／409 顯示伺服器說明（例如 Email／手機已被使用），5xx／斷線維持通用訊息。
- **登入**：欄位「手機或 Email」；`lib/core/identity.dart` 的手機／Email 正規化與後端 `CustomerPayloads` 規則一致，送出正規化值；401 一律「手機／Email 或密碼不正確」。
- **會員中心**：顯示 Email、驗證狀態、手機；移除修改暱稱；頁首顯示「會員中心」，不顯示系統產生的 `username`／`displayName`。驗證信目前為測試環境模擬、不會真的寄出，所以只顯示狀態。
- **舊版殘留**：升級前留下的「修改暱稱」待核對操作只能重讀核對後解除，不會再送 PATCH。
- **綠界**：付款清單 `provider=ECPAY`（網站發起的綠界測試付款）在 App 只顯示、不提供模擬成功／失敗（後端也會拒絕）。
- **不變**：Bearer／refresh 輪替／secure storage／pending UUID 機制、`storage.dart`、`Writes` 未改；`pubspec.lock` 未變。
- **測試（本機 Windows，Flutter 3.47.6 同 CI 釘選 commit，SDK 在忽略的 `work/flutter`）**：`dart format` 無變更；`flutter analyze` 0 issue；`flutter test` 24 通過、2 個 opt-in live 測試 skip（新增 `test/contact_login_test.dart` 11 項）。對本機隔離後端（figura-api `feat/buy-now` 建置＝含 contact-only-login，隔離 demo DB）：`live_socket_test` 2 項通過（新增「手機＋Email 註冊、重複 409、Email 大寫登入、refresh 輪替、修改暱稱 403、登出清除 refresh、手機重新登入、內部帳號名稱 401」，原有購物／預購／付款流程）；debug browser harness `smoke_browser.cjs` 11 項 UI 通過；`flutter build web --release` 成功。
- **發布前檢查（同日）**：版本升到 `0.2.1+4`（公開 `sandbox-latest` 為 0.2.0+3）。在本分支手動執行 `android-sandbox-apk.yml`（run 44262631768）：Linux 上 format／analyze／test 通過、APK 建置成功、**publish 步驟 skipped**，`sandbox-latest` 未變（仍為 2026-11-10、59f041d）。Artifact 靜態檢查：SHA256 相符、package `dev.jackteng.figura`、versionCode 3→4、v2 簽章憑證與公開版相同（可覆蓋升級）、3 個 ABI、內建沙盒 API。新版 App 對目前 figura-api **main** 後端 live 測試也通過（註冊、409、Email 登入、refresh、登出、手機重新登入、購物），所以 App 可以先於後端上線。Release 說明與 README 示範帳號改為 Email `demo-customer@example.com`（需伺服器每日重置種子配合）。**APK 未安裝到任何裝置或模擬器。**
- **未做**：本機沒有 Android SDK，**未建置 APK、未跑 Android 模擬器／原生 `verify_android.py`**（已改用新欄位，未實跑）；iOS 未驗證。本 repo 沒有 PR 自動 CI（只有手動、會發布 sandbox APK 的 workflow，未觸發）。

更新：2026-10-08。獨立私人 Flutter 顧客 App 第一版已完成；本輪完成 Android 模擬器原生核心驗收與可安裝測試 APK 0.1.1+2，補商家正式簽章設定及 iOS Keychain entitlement。仍共用 shop_bak_ap 後端；Shop_back Vue 網站及員工後台保留。實體手機、iOS build、商家正式簽章／上架與正式營業尚未完成。

## 已實作的顧客流程

Flutter3.47.6／Dart3.13.5、Riverpod／Dio／GoRouter／Flutter Secure Storage。會員註冊登入／本裝置登出、現貨及預購商品／主圖、版本購物車、本人地址、結帳／模擬付款、本人訂單／取消、退款退貨及到貨／配送安全進度。現貨與預購各自資源，共用後端，不複製業務服務或另開產品資料庫。

access 僅記憶體，refresh/device/pending 僅原生安全儲存。未知寫入保留原 owner／UUID／body、凍結新寫入；UUID 操作只重試原操作，版本寫入先讀核對，不盲目重送。ACK 後讀取失敗只重讀。原第一版的實作、真 Dart socket／browser harness 及後端故障證據見[2026-10-07 歷史交接](verification/customer-app-handoff-2026-10-07.md)。

## 本輪原生驗收

- Android29 x86_64 模擬器、真 NativeStore／AndroidKeyStore 加密偏好儲存與真 Spring／MySQL／Redis API。seed／resume／version／resolve **4 個核心階段通過**：程序重開保留 device／refresh 輪替與原顧客；已提交訂單回覆遺失後保留原 UUID/body，兩次請求得到同一單；ACK 後 GET503 不恢復待寫操作；版本購物車回覆遺失只送一次，不同顧客不接管原 pending，原顧客再登入讀取核對。偏好檔沒有本輪觀察到的明文 access／refresh／device 值。不能據此宣稱實體硬體安全儲存已驗收。
- 最終正式入口 debug APK 覆蓋更新、帳戶／冷啟動／HOME 背景返回／登出及登出後重開，**8 項手動畫面／生命週期檢查通過**；ADB 操作、實際畫面逐一查看，登出前後原生 secure refresh 欄位另外核對。核心階段與手動檢查分開計數，safe JSON 的10個核心群組不膨脹為個別子測試總數。
- **完整 UI 自動化未通過**：軟體模擬器 System UI ANR 遮住 selector，續跑 UiAutomator dump45秒逾時。Skia override 的 HOME 返回持續黑畫面，該情境不算 UI 通過；最終預設 renderer 背景返回曾短暫黑畫面，之後畫面確認恢復原帳戶。無 KVM 的環境不能用來判定實體手機效能；真機須覆驗預設 renderer。

## 建置及回歸

- dart format 無變更，`flutter analyze` 無 issue，unit/widget **13 通過、1 預設 live socket skip**。本輪未重跑 live socket 與 browser harness；前輪 live1／browser11／website HTTP153 屬歷史證據。
- Android debug 與 unsigned release 建置成功。Gradle 改2GiB heap／2 workers，避免8GiB雲端環境同時建置及模擬器造成 OOM；建置與装置測試順序執行。
- 正式簽章讀 ignored `android/key.properties`：缺檔產 unsigned、部分欄位直接拒絕，完整設定使用商家 key。部分設定拒絕及完整路徑以拋棄式開發 key 驗證成功，並已移除設定、恢復 unsigned release；未提供商家 key，不宣稱正式簽章完成。
- iOS own-app Keychain entitlement 已套 Debug／Profile／Release；plist 靜態解析通過，ATS 未放寬，最低iOS15。Linux 沒有 Xcode，**未做 iOS build 或 Keychain 執行驗證**。
- 專用新空 elpsy-app-device-20261008 scope：後端完整 `mvn package` **262 項：260 通過、2 既有 fixture skip、0 failure/error**；原生真 HTTP **19 通過**；資料庫 **39 項 invariant 全0**、Flyway history18、V1–V18 bytes 不變；Vue `npm run build`（vue-tsc／Vite）成功。後端及 Vue 產品程式本輪未變更。

## 測試 APK 與安裝

已交付[私人草稿測試版本](https://github.com/jackteng-dev/Shop_app/releases/tag/untagged-2e7d99bc1f7c451ca04d)（tag `v0.1.1-device-test`），檔案 `ELPSY-Shop-0.1.1-android-test.apk`；需登入有權限的GitHub帳號。版本0.1.1／code2，com.elpsy.elpsy_shop，Android7/API24以上，arm32／arm64／x86_64，開發簽章。

原雲端APK附件上傳端點401；改以手動GitHub Actions從提交 `02beccc7facebfce377b5ec76d749bbbadc32484` 重建，format／analyze／test／build／artifact／私人草稿上傳步驟均成功。[建置紀錄](https://github.com/jackteng-dev/Shop_app/actions/runs/37712548885)，備用Actions artifact保留至2026-10-22。沒有啟用付費或公开發布。下載回來的交付檔 **180297725 bytes**、開發簽章／版本／3 ABIs確認，SHA256與GitHub server digest及附檔SHA256SUMS一致：

`4ac11c22115f0c073b91247f8fe1e42e26aef18fa1a07b0bc447f320899f06d1`。

**證據分開**：上文原生核心4階段／手動UI8項屬已驗收的雲端原APK（180300193 bytes，SHA256 `9640f0c154a99f80a02d2e9d670f36777ec2dec73ae9bd168cd5be3d1cab3b43`）；實際交付是同產品原始碼的CI重新建置檔，簽章／SHA不同，**尚未做裝置測試**。新簽章不能直接更新原雲端開發簽章APK，先核對測試資料及憑證，不自動卸載。

API `http://127.0.0.1:9090/ELPSY/api/` 需要手機 USB adb reverse 連使用者電腦自己的隔離 demo。APK 沒有會員帳密、不連目前雲端測試後端。unsigned release 的 shop.example 僅編譯示範，不能安裝或視為部署。詳[安裝、原生重跑、正式簽章及 Mac iOS 步驟](DEVICE_ACCEPTANCE.md)。

## 重要檔案與證據

lib/core/api.dart／storage.dart、lib/app.dart、features；本輪 test_support/native_main.dart、scripts/verify_android.py、android/app/build.gradle.kts／gradle.properties、ios/Runner/Keychain.entitlements／project.pbxproj、DEVICE_ACCEPTANCE、CLOUD_LOCAL_FOLLOWUP。safe證據：[customer-app-device-2026-10-08.json](verification/customer-app-device-2026-10-08.json)。SDK／fixture／帳密／token／原始日誌／畫面／APK 留 ignored work/build；只交付產品入口測試APK，不交付native probe或測試key release。

## 下一步與收尾

下一步是實體 Android USB 安裝，覆驗預設 renderer、背景／冷啟動、斷網／未知結果、同簽章更新及 Keystore；iOS 需 Mac／Xcode、Apple Team 與有效 HTTPS 測試API。正式域名／部署、商家 Android key／平台帳號、真 provider／政策及營運另待驗收。整筆預購 MVP 已完成；訂金尾款、延期、部分退款仍選擇性擴充，不默默加作 MVP 必要條件。

本輪先 fetch／遠端交接／status/log/diff／ff-only，以三倉庫各自 main 保存、不 force。僅封存自己1商品／關閉1批次，停止自有API／controller／模擬器，移除專用3容器／2 volumes／network，核對23306／27379／28333／29092／29102皆關閉；未操作原DB、其他作品或真人訊息。付款／配送／退款／通知仍mock。
