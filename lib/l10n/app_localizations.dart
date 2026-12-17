import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @ui001.
  ///
  /// In zh, this message translates to:
  /// **'無法確認登入狀態'**
  String get ui001;

  /// No description provided for @ui002.
  ///
  /// In zh, this message translates to:
  /// **'重新連線'**
  String get ui002;

  /// No description provided for @ui003.
  ///
  /// In zh, this message translates to:
  /// **'清除本機登入並繼續'**
  String get ui003;

  /// No description provided for @ui004.
  ///
  /// In zh, this message translates to:
  /// **'會員中心'**
  String get ui004;

  /// No description provided for @ui005.
  ///
  /// In zh, this message translates to:
  /// **'收藏品商店'**
  String get ui005;

  /// No description provided for @ui006.
  ///
  /// In zh, this message translates to:
  /// **'現貨'**
  String get ui006;

  /// No description provided for @ui007.
  ///
  /// In zh, this message translates to:
  /// **'預購'**
  String get ui007;

  /// No description provided for @ui008.
  ///
  /// In zh, this message translates to:
  /// **'購物車'**
  String get ui008;

  /// No description provided for @ui009.
  ///
  /// In zh, this message translates to:
  /// **'訂單'**
  String get ui009;

  /// No description provided for @ui010.
  ///
  /// In zh, this message translates to:
  /// **'會員'**
  String get ui010;

  /// No description provided for @ui011.
  ///
  /// In zh, this message translates to:
  /// **'正在確認操作…'**
  String get ui011;

  /// No description provided for @ui012.
  ///
  /// In zh, this message translates to:
  /// **'上一筆操作尚未確認。新寫入已暫停，請先核對。'**
  String get ui012;

  /// No description provided for @ui013.
  ///
  /// In zh, this message translates to:
  /// **'已確認原操作'**
  String get ui013;

  /// No description provided for @ui014.
  ///
  /// In zh, this message translates to:
  /// **'以原編號核對／重試'**
  String get ui014;

  /// No description provided for @ui015.
  ///
  /// In zh, this message translates to:
  /// **'目前伺服器資料'**
  String get ui015;

  /// No description provided for @ui016.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有資料'**
  String get ui016;

  /// No description provided for @ui017.
  ///
  /// In zh, this message translates to:
  /// **'保留待核對'**
  String get ui017;

  /// No description provided for @ui018.
  ///
  /// In zh, this message translates to:
  /// **'已核對，解除鎖定'**
  String get ui018;

  /// No description provided for @ui019.
  ///
  /// In zh, this message translates to:
  /// **'重讀目前資料並核對'**
  String get ui019;

  /// No description provided for @ui020.
  ///
  /// In zh, this message translates to:
  /// **'手機／Email 或密碼不正確'**
  String get ui020;

  /// No description provided for @ui021.
  ///
  /// In zh, this message translates to:
  /// **'收藏，從這裡開始。'**
  String get ui021;

  /// No description provided for @ui022.
  ///
  /// In zh, this message translates to:
  /// **'建立 Figura 會員'**
  String get ui022;

  /// No description provided for @ui023.
  ///
  /// In zh, this message translates to:
  /// **'登入後管理收藏與訂單'**
  String get ui023;

  /// No description provided for @ui024.
  ///
  /// In zh, this message translates to:
  /// **'手機或 Email'**
  String get ui024;

  /// No description provided for @ui025.
  ///
  /// In zh, this message translates to:
  /// **'請輸入 09 開頭的手機號碼或有效的 Email'**
  String get ui025;

  /// No description provided for @ui026.
  ///
  /// In zh, this message translates to:
  /// **'手機號碼'**
  String get ui026;

  /// No description provided for @ui027.
  ///
  /// In zh, this message translates to:
  /// **'請輸入 09 開頭的 10 碼手機'**
  String get ui027;

  /// No description provided for @ui028.
  ///
  /// In zh, this message translates to:
  /// **'Email 格式不正確'**
  String get ui028;

  /// No description provided for @ui029.
  ///
  /// In zh, this message translates to:
  /// **'密碼'**
  String get ui029;

  /// No description provided for @ui030.
  ///
  /// In zh, this message translates to:
  /// **'請填寫密碼'**
  String get ui030;

  /// No description provided for @ui031.
  ///
  /// In zh, this message translates to:
  /// **'密碼不可超過 72 bytes'**
  String get ui031;

  /// No description provided for @ui032.
  ///
  /// In zh, this message translates to:
  /// **'密碼至少 12 字元'**
  String get ui032;

  /// No description provided for @ui033.
  ///
  /// In zh, this message translates to:
  /// **'處理中…'**
  String get ui033;

  /// No description provided for @ui034.
  ///
  /// In zh, this message translates to:
  /// **'註冊並登入'**
  String get ui034;

  /// No description provided for @ui035.
  ///
  /// In zh, this message translates to:
  /// **'登入'**
  String get ui035;

  /// No description provided for @ui036.
  ///
  /// In zh, this message translates to:
  /// **'已有帳號，登入'**
  String get ui036;

  /// No description provided for @ui037.
  ///
  /// In zh, this message translates to:
  /// **'建立新帳號'**
  String get ui037;

  /// No description provided for @ui038.
  ///
  /// In zh, this message translates to:
  /// **'政策與說明'**
  String get ui038;

  /// No description provided for @ui039.
  ///
  /// In zh, this message translates to:
  /// **'政策助理（實驗）'**
  String get ui039;

  /// No description provided for @ui040.
  ///
  /// In zh, this message translates to:
  /// **'會員資料'**
  String get ui040;

  /// No description provided for @ui041.
  ///
  /// In zh, this message translates to:
  /// **'Email 已驗證'**
  String get ui041;

  /// No description provided for @ui042.
  ///
  /// In zh, this message translates to:
  /// **'Email 尚未驗證'**
  String get ui042;

  /// No description provided for @ui043.
  ///
  /// In zh, this message translates to:
  /// **'手機：{p0}'**
  String ui043(String p0);

  /// No description provided for @ui044.
  ///
  /// In zh, this message translates to:
  /// **'Email：{p0}'**
  String ui044(String p0);

  /// No description provided for @ui045.
  ///
  /// In zh, this message translates to:
  /// **'未設定'**
  String get ui045;

  /// No description provided for @ui046.
  ///
  /// In zh, this message translates to:
  /// **'會員權益中心'**
  String get ui046;

  /// No description provided for @ui047.
  ///
  /// In zh, this message translates to:
  /// **'優惠券中心'**
  String get ui047;

  /// No description provided for @ui048.
  ///
  /// In zh, this message translates to:
  /// **'我的收藏'**
  String get ui048;

  /// No description provided for @ui049.
  ///
  /// In zh, this message translates to:
  /// **'通知設定'**
  String get ui049;

  /// No description provided for @ui050.
  ///
  /// In zh, this message translates to:
  /// **'推播裝置'**
  String get ui050;

  /// No description provided for @ui051.
  ///
  /// In zh, this message translates to:
  /// **'已綁定帳號'**
  String get ui051;

  /// No description provided for @ui052.
  ///
  /// In zh, this message translates to:
  /// **'客服中心'**
  String get ui052;

  /// No description provided for @ui053.
  ///
  /// In zh, this message translates to:
  /// **'我的出貨'**
  String get ui053;

  /// No description provided for @ui054.
  ///
  /// In zh, this message translates to:
  /// **'收件地址'**
  String get ui054;

  /// No description provided for @ui055.
  ///
  /// In zh, this message translates to:
  /// **'登出此裝置'**
  String get ui055;

  /// No description provided for @ui056.
  ///
  /// In zh, this message translates to:
  /// **'目前付款與配送為模擬流程，尚未接入正式服務。'**
  String get ui056;

  /// No description provided for @ui057.
  ///
  /// In zh, this message translates to:
  /// **'操作失敗，請稍後重試'**
  String get ui057;

  /// No description provided for @ui058.
  ///
  /// In zh, this message translates to:
  /// **'請填寫{p0}'**
  String ui058(String p0);

  /// No description provided for @ui059.
  ///
  /// In zh, this message translates to:
  /// **'無法讀取資料'**
  String get ui059;

  /// No description provided for @ui060.
  ///
  /// In zh, this message translates to:
  /// **'重新讀取'**
  String get ui060;

  /// No description provided for @ui061.
  ///
  /// In zh, this message translates to:
  /// **'上一頁'**
  String get ui061;

  /// No description provided for @ui062.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 頁 · 共 {p1} 筆'**
  String ui062(String p0, String p1);

  /// No description provided for @ui063.
  ///
  /// In zh, this message translates to:
  /// **'下一頁'**
  String get ui063;

  /// No description provided for @ui064.
  ///
  /// In zh, this message translates to:
  /// **'優惠活動'**
  String get ui064;

  /// No description provided for @ui065.
  ///
  /// In zh, this message translates to:
  /// **'發售日曆'**
  String get ui065;

  /// No description provided for @ui066.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有開放的預購批次'**
  String get ui066;

  /// No description provided for @ui067.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有上架商品'**
  String get ui067;

  /// No description provided for @ui068.
  ///
  /// In zh, this message translates to:
  /// **'查看款式與價格'**
  String get ui068;

  /// No description provided for @ui069.
  ///
  /// In zh, this message translates to:
  /// **'截單 {p0}'**
  String ui069(String p0);

  /// No description provided for @ui070.
  ///
  /// In zh, this message translates to:
  /// **'價格'**
  String get ui070;

  /// No description provided for @ui071.
  ///
  /// In zh, this message translates to:
  /// **'可購買'**
  String get ui071;

  /// No description provided for @ui072.
  ///
  /// In zh, this message translates to:
  /// **'暫時售完'**
  String get ui072;

  /// No description provided for @ui073.
  ///
  /// In zh, this message translates to:
  /// **'加入購物車'**
  String get ui073;

  /// No description provided for @ui074.
  ///
  /// In zh, this message translates to:
  /// **'最多 99 件'**
  String get ui074;

  /// No description provided for @ui075.
  ///
  /// In zh, this message translates to:
  /// **'已加入購物車'**
  String get ui075;

  /// No description provided for @ui076.
  ///
  /// In zh, this message translates to:
  /// **'登入後購買'**
  String get ui076;

  /// No description provided for @ui077.
  ///
  /// In zh, this message translates to:
  /// **'單價'**
  String get ui077;

  /// No description provided for @ui078.
  ///
  /// In zh, this message translates to:
  /// **'剩餘預購名額 {p0}'**
  String ui078(String p0);

  /// No description provided for @ui079.
  ///
  /// In zh, this message translates to:
  /// **'付款方式：訂金 {p0}／件，到貨通知後 {p1} 天內付尾款'**
  String ui079(String p0, String p1);

  /// No description provided for @ui080.
  ///
  /// In zh, this message translates to:
  /// **'付款方式：下單付清全額'**
  String get ui080;

  /// No description provided for @ui081.
  ///
  /// In zh, this message translates to:
  /// **'預估到貨 {p0} ～ {p1}'**
  String ui081(String p0, String p1);

  /// No description provided for @ui082.
  ///
  /// In zh, this message translates to:
  /// **'同一批次最多 100 件'**
  String get ui082;

  /// No description provided for @ui083.
  ///
  /// In zh, this message translates to:
  /// **'直接預購下單'**
  String get ui083;

  /// No description provided for @ui084.
  ///
  /// In zh, this message translates to:
  /// **'預購名額獨立於現貨庫存。到貨日期為預估時間。'**
  String get ui084;

  /// No description provided for @ui085.
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get ui085;

  /// No description provided for @ui086.
  ///
  /// In zh, this message translates to:
  /// **'價格低到高'**
  String get ui086;

  /// No description provided for @ui087.
  ///
  /// In zh, this message translates to:
  /// **'價格高到低'**
  String get ui087;

  /// No description provided for @ui088.
  ///
  /// In zh, this message translates to:
  /// **'發售日近到遠'**
  String get ui088;

  /// No description provided for @ui089.
  ///
  /// In zh, this message translates to:
  /// **'發售日遠到近'**
  String get ui089;

  /// No description provided for @ui090.
  ///
  /// In zh, this message translates to:
  /// **'相關度'**
  String get ui090;

  /// No description provided for @ui091.
  ///
  /// In zh, this message translates to:
  /// **'搜尋商品'**
  String get ui091;

  /// No description provided for @ui092.
  ///
  /// In zh, this message translates to:
  /// **'名稱、角色、作品或品牌'**
  String get ui092;

  /// No description provided for @ui093.
  ///
  /// In zh, this message translates to:
  /// **'送出搜尋'**
  String get ui093;

  /// No description provided for @ui094.
  ///
  /// In zh, this message translates to:
  /// **'智慧搜尋（實驗）'**
  String get ui094;

  /// No description provided for @ui095.
  ///
  /// In zh, this message translates to:
  /// **'已套用篩選，使用一般搜尋'**
  String get ui095;

  /// No description provided for @ui096.
  ///
  /// In zh, this message translates to:
  /// **'排序'**
  String get ui096;

  /// No description provided for @ui097.
  ///
  /// In zh, this message translates to:
  /// **'篩選'**
  String get ui097;

  /// No description provided for @ui098.
  ///
  /// In zh, this message translates to:
  /// **'篩選（{p0}）'**
  String ui098(String p0);

  /// No description provided for @ui099.
  ///
  /// In zh, this message translates to:
  /// **'目前以關鍵字搜尋顯示結果'**
  String get ui099;

  /// No description provided for @ui100.
  ///
  /// In zh, this message translates to:
  /// **'顯示 {p0} 筆'**
  String ui100(String p0);

  /// No description provided for @ui101.
  ///
  /// In zh, this message translates to:
  /// **'價格未提供'**
  String get ui101;

  /// No description provided for @ui102.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 起'**
  String ui102(String p0);

  /// No description provided for @ui103.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 筆'**
  String ui103(String p0);

  /// No description provided for @ui104.
  ///
  /// In zh, this message translates to:
  /// **'無法載入更多商品'**
  String get ui104;

  /// No description provided for @ui105.
  ///
  /// In zh, this message translates to:
  /// **'重試載入更多'**
  String get ui105;

  /// No description provided for @ui106.
  ///
  /// In zh, this message translates to:
  /// **'載入更多'**
  String get ui106;

  /// No description provided for @ui107.
  ///
  /// In zh, this message translates to:
  /// **'可售狀態'**
  String get ui107;

  /// No description provided for @ui108.
  ///
  /// In zh, this message translates to:
  /// **'品牌'**
  String get ui108;

  /// No description provided for @ui109.
  ///
  /// In zh, this message translates to:
  /// **'作品'**
  String get ui109;

  /// No description provided for @ui110.
  ///
  /// In zh, this message translates to:
  /// **'分類'**
  String get ui110;

  /// No description provided for @ui111.
  ///
  /// In zh, this message translates to:
  /// **'比例'**
  String get ui111;

  /// No description provided for @ui112.
  ///
  /// In zh, this message translates to:
  /// **'材質'**
  String get ui112;

  /// No description provided for @ui113.
  ///
  /// In zh, this message translates to:
  /// **'類型'**
  String get ui113;

  /// No description provided for @ui114.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get ui114;

  /// No description provided for @ui115.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get ui115;

  /// No description provided for @ui116.
  ///
  /// In zh, this message translates to:
  /// **'請輸入有效的非負整數'**
  String get ui116;

  /// No description provided for @ui117.
  ///
  /// In zh, this message translates to:
  /// **'最低價不可高於最高價'**
  String get ui117;

  /// No description provided for @ui118.
  ///
  /// In zh, this message translates to:
  /// **'篩選商品'**
  String get ui118;

  /// No description provided for @ui119.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get ui119;

  /// No description provided for @ui120.
  ///
  /// In zh, this message translates to:
  /// **'最低價格（NT\$）'**
  String get ui120;

  /// No description provided for @ui121.
  ///
  /// In zh, this message translates to:
  /// **'最高價格（NT\$）'**
  String get ui121;

  /// No description provided for @ui122.
  ///
  /// In zh, this message translates to:
  /// **'只看限定'**
  String get ui122;

  /// No description provided for @ui123.
  ///
  /// In zh, this message translates to:
  /// **'目前條件共 {p0} 筆'**
  String ui123(String p0);

  /// No description provided for @ui124.
  ///
  /// In zh, this message translates to:
  /// **'商品價格 {p0} ～ {p1}'**
  String ui124(String p0, String p1);

  /// No description provided for @ui125.
  ///
  /// In zh, this message translates to:
  /// **'清除篩選'**
  String get ui125;

  /// No description provided for @ui126.
  ///
  /// In zh, this message translates to:
  /// **'套用篩選'**
  String get ui126;

  /// No description provided for @ui127.
  ///
  /// In zh, this message translates to:
  /// **'沒有符合的選項'**
  String get ui127;

  /// No description provided for @ui128.
  ///
  /// In zh, this message translates to:
  /// **'售完'**
  String get ui128;

  /// No description provided for @ui129.
  ///
  /// In zh, this message translates to:
  /// **'樹脂'**
  String get ui129;

  /// No description provided for @ui130.
  ///
  /// In zh, this message translates to:
  /// **'聚石'**
  String get ui130;

  /// No description provided for @ui131.
  ///
  /// In zh, this message translates to:
  /// **'金屬'**
  String get ui131;

  /// No description provided for @ui132.
  ///
  /// In zh, this message translates to:
  /// **'布料'**
  String get ui132;

  /// No description provided for @ui133.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get ui133;

  /// No description provided for @ui134.
  ///
  /// In zh, this message translates to:
  /// **'完成品'**
  String get ui134;

  /// No description provided for @ui135.
  ///
  /// In zh, this message translates to:
  /// **'可動模型'**
  String get ui135;

  /// No description provided for @ui136.
  ///
  /// In zh, this message translates to:
  /// **'組裝模型'**
  String get ui136;

  /// No description provided for @ui137.
  ///
  /// In zh, this message translates to:
  /// **'景品'**
  String get ui137;

  /// No description provided for @ui138.
  ///
  /// In zh, this message translates to:
  /// **'盒玩'**
  String get ui138;

  /// No description provided for @ui139.
  ///
  /// In zh, this message translates to:
  /// **'雕像'**
  String get ui139;

  /// No description provided for @ui140.
  ///
  /// In zh, this message translates to:
  /// **'布偶'**
  String get ui140;

  /// No description provided for @ui141.
  ///
  /// In zh, this message translates to:
  /// **'一般版'**
  String get ui141;

  /// No description provided for @ui142.
  ///
  /// In zh, this message translates to:
  /// **'限定版'**
  String get ui142;

  /// No description provided for @ui143.
  ///
  /// In zh, this message translates to:
  /// **'特典版'**
  String get ui143;

  /// No description provided for @ui144.
  ///
  /// In zh, this message translates to:
  /// **'豪華版'**
  String get ui144;

  /// No description provided for @ui145.
  ///
  /// In zh, this message translates to:
  /// **'無比例'**
  String get ui145;

  /// No description provided for @ui146.
  ///
  /// In zh, this message translates to:
  /// **'AI 虛構展示商品'**
  String get ui146;

  /// No description provided for @ui147.
  ///
  /// In zh, this message translates to:
  /// **'預購截止 {p0}'**
  String ui147(String p0);

  /// No description provided for @ui148.
  ///
  /// In zh, this message translates to:
  /// **'預計到貨 {p0} ～ {p1}'**
  String ui148(String p0, String p1);

  /// No description provided for @ui149.
  ///
  /// In zh, this message translates to:
  /// **'角色'**
  String get ui149;

  /// No description provided for @ui150.
  ///
  /// In zh, this message translates to:
  /// **'製造商'**
  String get ui150;

  /// No description provided for @ui151.
  ///
  /// In zh, this message translates to:
  /// **'全高（mm）'**
  String get ui151;

  /// No description provided for @ui152.
  ///
  /// In zh, this message translates to:
  /// **'尺寸'**
  String get ui152;

  /// No description provided for @ui153.
  ///
  /// In zh, this message translates to:
  /// **'設定材質（概念）'**
  String get ui153;

  /// No description provided for @ui154.
  ///
  /// In zh, this message translates to:
  /// **'商品類型'**
  String get ui154;

  /// No description provided for @ui155.
  ///
  /// In zh, this message translates to:
  /// **'限定'**
  String get ui155;

  /// No description provided for @ui156.
  ///
  /// In zh, this message translates to:
  /// **'是'**
  String get ui156;

  /// No description provided for @ui157.
  ///
  /// In zh, this message translates to:
  /// **'否'**
  String get ui157;

  /// No description provided for @ui158.
  ///
  /// In zh, this message translates to:
  /// **'配件 {p0}'**
  String ui158(String p0);

  /// No description provided for @ui159.
  ///
  /// In zh, this message translates to:
  /// **'預計發售日'**
  String get ui159;

  /// No description provided for @ui160.
  ///
  /// In zh, this message translates to:
  /// **'預計發售月份'**
  String get ui160;

  /// No description provided for @ui161.
  ///
  /// In zh, this message translates to:
  /// **'規格補充'**
  String get ui161;

  /// No description provided for @ui162.
  ///
  /// In zh, this message translates to:
  /// **'商品規格'**
  String get ui162;

  /// No description provided for @ui163.
  ///
  /// In zh, this message translates to:
  /// **'3D 檢視（{p0}）'**
  String ui163(String p0);

  /// No description provided for @ui164.
  ///
  /// In zh, this message translates to:
  /// **'來源：{p0}'**
  String ui164(String p0);

  /// No description provided for @ui165.
  ///
  /// In zh, this message translates to:
  /// **'來源標示：{p0}'**
  String ui165(String p0);

  /// No description provided for @ui166.
  ///
  /// In zh, this message translates to:
  /// **'授權：{p0}'**
  String ui166(String p0);

  /// No description provided for @ui167.
  ///
  /// In zh, this message translates to:
  /// **'廠商提供'**
  String get ui167;

  /// No description provided for @ui168.
  ///
  /// In zh, this message translates to:
  /// **'取得授權'**
  String get ui168;

  /// No description provided for @ui169.
  ///
  /// In zh, this message translates to:
  /// **'店家自製'**
  String get ui169;

  /// No description provided for @ui170.
  ///
  /// In zh, this message translates to:
  /// **'AI 生成'**
  String get ui170;

  /// No description provided for @ui171.
  ///
  /// In zh, this message translates to:
  /// **'3D 檢視'**
  String get ui171;

  /// No description provided for @ui172.
  ///
  /// In zh, this message translates to:
  /// **'此裝置無法顯示 3D 模型'**
  String get ui172;

  /// No description provided for @ui173.
  ///
  /// In zh, this message translates to:
  /// **'重試'**
  String get ui173;

  /// No description provided for @ui174.
  ///
  /// In zh, this message translates to:
  /// **'以 AR 檢視（實際尺寸）'**
  String get ui174;

  /// No description provided for @ui175.
  ///
  /// In zh, this message translates to:
  /// **'AR 依裝置支援而定，尺寸僅供參考'**
  String get ui175;

  /// No description provided for @ui176.
  ///
  /// In zh, this message translates to:
  /// **'返回商品'**
  String get ui176;

  /// No description provided for @ui177.
  ///
  /// In zh, this message translates to:
  /// **'完整主圖'**
  String get ui177;

  /// No description provided for @ui178.
  ///
  /// In zh, this message translates to:
  /// **'另一視角'**
  String get ui178;

  /// No description provided for @ui179.
  ///
  /// In zh, this message translates to:
  /// **'臉部特寫'**
  String get ui179;

  /// No description provided for @ui180.
  ///
  /// In zh, this message translates to:
  /// **'配件／底座特寫'**
  String get ui180;

  /// No description provided for @ui181.
  ///
  /// In zh, this message translates to:
  /// **'情境展示'**
  String get ui181;

  /// No description provided for @ui182.
  ///
  /// In zh, this message translates to:
  /// **'已定稿背面'**
  String get ui182;

  /// No description provided for @ui183.
  ///
  /// In zh, this message translates to:
  /// **'AI 生成示意圖，非實物攝影；此圖組不代表可操作的 3D 模型。'**
  String get ui183;

  /// No description provided for @ui184.
  ///
  /// In zh, this message translates to:
  /// **'商品圖片'**
  String get ui184;

  /// No description provided for @ui185.
  ///
  /// In zh, this message translates to:
  /// **'更多商品圖片暫時無法載入，目前仍可查看主圖。'**
  String get ui185;

  /// No description provided for @ui186.
  ///
  /// In zh, this message translates to:
  /// **'放大檢視{p0}'**
  String ui186(String p0);

  /// No description provided for @ui187.
  ///
  /// In zh, this message translates to:
  /// **'關閉'**
  String get ui187;

  /// No description provided for @ui188.
  ///
  /// In zh, this message translates to:
  /// **'{p0}，第 {p1} 張'**
  String ui188(String p0, String p1);

  /// No description provided for @ui189.
  ///
  /// In zh, this message translates to:
  /// **'我的購物車'**
  String get ui189;

  /// No description provided for @ui190.
  ///
  /// In zh, this message translates to:
  /// **'購物車還沒有商品'**
  String get ui190;

  /// No description provided for @ui191.
  ///
  /// In zh, this message translates to:
  /// **'數量 {p0}'**
  String ui191(String p0);

  /// No description provided for @ui192.
  ///
  /// In zh, this message translates to:
  /// **'商品已下架'**
  String get ui192;

  /// No description provided for @ui193.
  ///
  /// In zh, this message translates to:
  /// **'可售數量不足'**
  String get ui193;

  /// No description provided for @ui194.
  ///
  /// In zh, this message translates to:
  /// **'請重新核對商品'**
  String get ui194;

  /// No description provided for @ui195.
  ///
  /// In zh, this message translates to:
  /// **'減少一件'**
  String get ui195;

  /// No description provided for @ui196.
  ///
  /// In zh, this message translates to:
  /// **'增加一件'**
  String get ui196;

  /// No description provided for @ui197.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get ui197;

  /// No description provided for @ui198.
  ///
  /// In zh, this message translates to:
  /// **'小計'**
  String get ui198;

  /// No description provided for @ui199.
  ///
  /// In zh, this message translates to:
  /// **'預購（結帳時每個批次各成一張訂單）'**
  String get ui199;

  /// No description provided for @ui200.
  ///
  /// In zh, this message translates to:
  /// **'預購 · {p0}'**
  String ui200(String p0);

  /// No description provided for @ui201.
  ///
  /// In zh, this message translates to:
  /// **'批次：{p0} · {p1}'**
  String ui201(String p0, String p1);

  /// No description provided for @ui202.
  ///
  /// In zh, this message translates to:
  /// **'數量 {p0} · 剩餘名額 {p1}'**
  String ui202(String p0, String p1);

  /// No description provided for @ui203.
  ///
  /// In zh, this message translates to:
  /// **'預購商品已下架'**
  String get ui203;

  /// No description provided for @ui204.
  ///
  /// In zh, this message translates to:
  /// **'批次已截單或尚未開放'**
  String get ui204;

  /// No description provided for @ui205.
  ///
  /// In zh, this message translates to:
  /// **'已過預購截止時間'**
  String get ui205;

  /// No description provided for @ui206.
  ///
  /// In zh, this message translates to:
  /// **'剩餘名額不足，請減少數量'**
  String get ui206;

  /// No description provided for @ui207.
  ///
  /// In zh, this message translates to:
  /// **'現貨小計'**
  String get ui207;

  /// No description provided for @ui208.
  ///
  /// In zh, this message translates to:
  /// **'預購小計'**
  String get ui208;

  /// No description provided for @ui209.
  ///
  /// In zh, this message translates to:
  /// **'商品合計'**
  String get ui209;

  /// No description provided for @ui210.
  ///
  /// In zh, this message translates to:
  /// **'確認結帳'**
  String get ui210;

  /// No description provided for @ui211.
  ///
  /// In zh, this message translates to:
  /// **'購物車不保留庫存或預購名額。結帳時系統會自動拆成現貨訂單與各預購批次的訂單，並再次確認價格與數量。'**
  String get ui211;

  /// No description provided for @ui212.
  ///
  /// In zh, this message translates to:
  /// **'新增地址'**
  String get ui212;

  /// No description provided for @ui213.
  ///
  /// In zh, this message translates to:
  /// **'請新增一筆收件地址'**
  String get ui213;

  /// No description provided for @ui214.
  ///
  /// In zh, this message translates to:
  /// **'編輯'**
  String get ui214;

  /// No description provided for @ui215.
  ///
  /// In zh, this message translates to:
  /// **'刪除'**
  String get ui215;

  /// No description provided for @ui216.
  ///
  /// In zh, this message translates to:
  /// **'收件人'**
  String get ui216;

  /// No description provided for @ui217.
  ///
  /// In zh, this message translates to:
  /// **'電話'**
  String get ui217;

  /// No description provided for @ui218.
  ///
  /// In zh, this message translates to:
  /// **'郵遞區號'**
  String get ui218;

  /// No description provided for @ui219.
  ///
  /// In zh, this message translates to:
  /// **'縣市'**
  String get ui219;

  /// No description provided for @ui220.
  ///
  /// In zh, this message translates to:
  /// **'行政區'**
  String get ui220;

  /// No description provided for @ui221.
  ///
  /// In zh, this message translates to:
  /// **'詳細地址'**
  String get ui221;

  /// No description provided for @ui222.
  ///
  /// In zh, this message translates to:
  /// **'新增收件地址'**
  String get ui222;

  /// No description provided for @ui223.
  ///
  /// In zh, this message translates to:
  /// **'編輯收件地址'**
  String get ui223;

  /// No description provided for @ui224.
  ///
  /// In zh, this message translates to:
  /// **'電話需為 8–15 位數字'**
  String get ui224;

  /// No description provided for @ui225.
  ///
  /// In zh, this message translates to:
  /// **'郵遞區號需為 3、5 或 6 位數'**
  String get ui225;

  /// No description provided for @ui226.
  ///
  /// In zh, this message translates to:
  /// **'內容過長'**
  String get ui226;

  /// No description provided for @ui227.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get ui227;

  /// No description provided for @ui228.
  ///
  /// In zh, this message translates to:
  /// **'儲存地址'**
  String get ui228;

  /// No description provided for @ui229.
  ///
  /// In zh, this message translates to:
  /// **'最多加入 3 個優惠碼'**
  String get ui229;

  /// No description provided for @ui230.
  ///
  /// In zh, this message translates to:
  /// **'優惠碼需為 3–32 位英數字、底線或連字號'**
  String get ui230;

  /// No description provided for @ui231.
  ///
  /// In zh, this message translates to:
  /// **'已加入此優惠碼'**
  String get ui231;

  /// No description provided for @ui232.
  ///
  /// In zh, this message translates to:
  /// **'預購結帳'**
  String get ui232;

  /// No description provided for @ui233.
  ///
  /// In zh, this message translates to:
  /// **'結帳'**
  String get ui233;

  /// No description provided for @ui234.
  ///
  /// In zh, this message translates to:
  /// **'發票'**
  String get ui234;

  /// No description provided for @ui235.
  ///
  /// In zh, this message translates to:
  /// **'若啟用模擬發票自動開立，將使用付款完成時的發票設定；預購訂金制於付清尾款時開立。'**
  String get ui235;

  /// No description provided for @ui236.
  ///
  /// In zh, this message translates to:
  /// **'發票設定'**
  String get ui236;

  /// No description provided for @ui237.
  ///
  /// In zh, this message translates to:
  /// **'我的發票'**
  String get ui237;

  /// No description provided for @ui238.
  ///
  /// In zh, this message translates to:
  /// **'確認商品'**
  String get ui238;

  /// No description provided for @ui239.
  ///
  /// In zh, this message translates to:
  /// **'數量'**
  String get ui239;

  /// No description provided for @ui240.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 件'**
  String ui240(String p0);

  /// No description provided for @ui241.
  ///
  /// In zh, this message translates to:
  /// **'訂金制：現在付訂金 {p0}，尾款到貨通知後 {p1} 天內支付'**
  String ui241(String p0, String p1);

  /// No description provided for @ui242.
  ///
  /// In zh, this message translates to:
  /// **'這次結帳會拆成 {p0} 張訂單：現貨一張、每個預購批次各一張，各自付款，依所選寄送方式出貨。'**
  String ui242(String p0);

  /// No description provided for @ui243.
  ///
  /// In zh, this message translates to:
  /// **'現貨訂單'**
  String get ui243;

  /// No description provided for @ui244.
  ///
  /// In zh, this message translates to:
  /// **'付款後等預購到齊一起寄出'**
  String get ui244;

  /// No description provided for @ui245.
  ///
  /// In zh, this message translates to:
  /// **'付款後出貨'**
  String get ui245;

  /// No description provided for @ui246.
  ///
  /// In zh, this message translates to:
  /// **'優惠折抵'**
  String get ui246;

  /// No description provided for @ui247.
  ///
  /// In zh, this message translates to:
  /// **'點數折抵'**
  String get ui247;

  /// No description provided for @ui248.
  ///
  /// In zh, this message translates to:
  /// **'購物金折抵'**
  String get ui248;

  /// No description provided for @ui249.
  ///
  /// In zh, this message translates to:
  /// **'這張訂單'**
  String get ui249;

  /// No description provided for @ui250.
  ///
  /// In zh, this message translates to:
  /// **'訂金制：現在付 {p0}，尾款 {p1} 到貨通知後支付'**
  String ui250(String p0, String p1);

  /// No description provided for @ui251.
  ///
  /// In zh, this message translates to:
  /// **'優惠券與優惠碼'**
  String get ui251;

  /// No description provided for @ui252.
  ///
  /// In zh, this message translates to:
  /// **'優惠碼與會員券各最多 3 個，折抵以伺服器報價為準。'**
  String get ui252;

  /// No description provided for @ui253.
  ///
  /// In zh, this message translates to:
  /// **'優惠碼'**
  String get ui253;

  /// No description provided for @ui254.
  ///
  /// In zh, this message translates to:
  /// **'加入優惠碼'**
  String get ui254;

  /// No description provided for @ui255.
  ///
  /// In zh, this message translates to:
  /// **'選擇優惠券'**
  String get ui255;

  /// No description provided for @ui256.
  ///
  /// In zh, this message translates to:
  /// **'已套用：{p0}{p1}'**
  String ui256(String p0, String p1);

  /// No description provided for @ui257.
  ///
  /// In zh, this message translates to:
  /// **'商品折抵'**
  String get ui257;

  /// No description provided for @ui258.
  ///
  /// In zh, this message translates to:
  /// **'運費折抵'**
  String get ui258;

  /// No description provided for @ui259.
  ///
  /// In zh, this message translates to:
  /// **'未套用：{p0}：{p1}'**
  String ui259(String p0, String p1);

  /// No description provided for @ui260.
  ///
  /// In zh, this message translates to:
  /// **'點數與購物金'**
  String get ui260;

  /// No description provided for @ui261.
  ///
  /// In zh, this message translates to:
  /// **'1 點折 1 元；先折點數再折購物金。實際可用量以報價為準，訂金制僅折尾款，每張訂單至少應付 1 元。'**
  String get ui261;

  /// No description provided for @ui262.
  ///
  /// In zh, this message translates to:
  /// **'點數餘額：{p0} 點'**
  String ui262(String p0);

  /// No description provided for @ui263.
  ///
  /// In zh, this message translates to:
  /// **'購物金餘額：{p0}'**
  String ui263(String p0);

  /// No description provided for @ui264.
  ///
  /// In zh, this message translates to:
  /// **'使用點數'**
  String get ui264;

  /// No description provided for @ui265.
  ///
  /// In zh, this message translates to:
  /// **'使用購物金'**
  String get ui265;

  /// No description provided for @ui266.
  ///
  /// In zh, this message translates to:
  /// **'全部使用{p0}'**
  String ui266(String p0);

  /// No description provided for @ui267.
  ///
  /// In zh, this message translates to:
  /// **'點數'**
  String get ui267;

  /// No description provided for @ui268.
  ///
  /// In zh, this message translates to:
  /// **'購物金'**
  String get ui268;

  /// No description provided for @ui269.
  ///
  /// In zh, this message translates to:
  /// **'請輸入 0–99999999 的整數'**
  String get ui269;

  /// No description provided for @ui270.
  ///
  /// In zh, this message translates to:
  /// **'更新折抵報價'**
  String get ui270;

  /// No description provided for @ui271.
  ///
  /// In zh, this message translates to:
  /// **'折抵輸入已變更，請先更新折抵報價。'**
  String get ui271;

  /// No description provided for @ui272.
  ///
  /// In zh, this message translates to:
  /// **'管理收件地址'**
  String get ui272;

  /// No description provided for @ui273.
  ///
  /// In zh, this message translates to:
  /// **'配送方式'**
  String get ui273;

  /// No description provided for @ui274.
  ///
  /// In zh, this message translates to:
  /// **'運費 {p0}{p1}'**
  String ui274(String p0, String p1);

  /// No description provided for @ui275.
  ///
  /// In zh, this message translates to:
  /// **'，滿 {p0} 免運'**
  String ui275(String p0);

  /// No description provided for @ui276.
  ///
  /// In zh, this message translates to:
  /// **'暫停使用'**
  String get ui276;

  /// No description provided for @ui277.
  ///
  /// In zh, this message translates to:
  /// **'取貨門市（測試門市）'**
  String get ui277;

  /// No description provided for @ui278.
  ///
  /// In zh, this message translates to:
  /// **'寄送方式'**
  String get ui278;

  /// No description provided for @ui279.
  ///
  /// In zh, this message translates to:
  /// **'分開寄'**
  String get ui279;

  /// No description provided for @ui280.
  ///
  /// In zh, this message translates to:
  /// **'現貨先寄，預購到貨再各自寄出（各自計運費）'**
  String get ui280;

  /// No description provided for @ui281.
  ///
  /// In zh, this message translates to:
  /// **'一起寄'**
  String get ui281;

  /// No description provided for @ui282.
  ///
  /// In zh, this message translates to:
  /// **'全部到齊後一次寄出（只算一次運費）'**
  String get ui282;

  /// No description provided for @ui283.
  ///
  /// In zh, this message translates to:
  /// **'共 {p0} 個包裹。出貨與配送為測試物流，不會實際寄送。'**
  String ui283(String p0);

  /// No description provided for @ui284.
  ///
  /// In zh, this message translates to:
  /// **'金額確認'**
  String get ui284;

  /// No description provided for @ui285.
  ///
  /// In zh, this message translates to:
  /// **'訂單數 {p0} 張'**
  String ui285(String p0);

  /// No description provided for @ui286.
  ///
  /// In zh, this message translates to:
  /// **'商品小計'**
  String get ui286;

  /// No description provided for @ui287.
  ///
  /// In zh, this message translates to:
  /// **'運費'**
  String get ui287;

  /// No description provided for @ui288.
  ///
  /// In zh, this message translates to:
  /// **'現在應付'**
  String get ui288;

  /// No description provided for @ui289.
  ///
  /// In zh, this message translates to:
  /// **'之後應付尾款'**
  String get ui289;

  /// No description provided for @ui290.
  ///
  /// In zh, this message translates to:
  /// **'上一筆結帳結果未確認：請用原編號核對／重試，金額與配送以原操作為準。'**
  String get ui290;

  /// No description provided for @ui291.
  ///
  /// In zh, this message translates to:
  /// **'原操作點數折抵'**
  String get ui291;

  /// No description provided for @ui292.
  ///
  /// In zh, this message translates to:
  /// **'原操作購物金折抵'**
  String get ui292;

  /// No description provided for @ui293.
  ///
  /// In zh, this message translates to:
  /// **'原操作應付金額'**
  String get ui293;

  /// No description provided for @ui294.
  ///
  /// In zh, this message translates to:
  /// **'合計'**
  String get ui294;

  /// No description provided for @ui295.
  ///
  /// In zh, this message translates to:
  /// **'付款為模擬流程（訂金制預購先付訂金，到貨通知後付尾款）。訂單建立後保留 30 分鐘，預購不晚於截單時間；多張訂單會一起建立，任一張無法建立就全部不建立。'**
  String get ui295;

  /// No description provided for @ui296.
  ///
  /// In zh, this message translates to:
  /// **'建立訂單'**
  String get ui296;

  /// No description provided for @ui297.
  ///
  /// In zh, this message translates to:
  /// **'已建立 {p0} 張訂單，請逐一付款'**
  String ui297(String p0);

  /// No description provided for @ui298.
  ///
  /// In zh, this message translates to:
  /// **'優惠僅適用於購物車結帳'**
  String get ui298;

  /// No description provided for @ui299.
  ///
  /// In zh, this message translates to:
  /// **'語言'**
  String get ui299;

  /// No description provided for @ui300.
  ///
  /// In zh, this message translates to:
  /// **'系統預設'**
  String get ui300;

  /// No description provided for @ui301.
  ///
  /// In zh, this message translates to:
  /// **'參考幣別'**
  String get ui301;

  /// No description provided for @ui302.
  ///
  /// In zh, this message translates to:
  /// **'我的評價'**
  String get ui302;

  /// No description provided for @ui303.
  ///
  /// In zh, this message translates to:
  /// **'最近瀏覽與個人化'**
  String get ui303;

  /// No description provided for @ui304.
  ///
  /// In zh, this message translates to:
  /// **'通知中心'**
  String get ui304;

  /// No description provided for @ui305.
  ///
  /// In zh, this message translates to:
  /// **'同作品'**
  String get ui305;

  /// No description provided for @ui306.
  ///
  /// In zh, this message translates to:
  /// **'同品牌'**
  String get ui306;

  /// No description provided for @ui307.
  ///
  /// In zh, this message translates to:
  /// **'同分類'**
  String get ui307;

  /// No description provided for @ui308.
  ///
  /// In zh, this message translates to:
  /// **'經常一起購買'**
  String get ui308;

  /// No description provided for @ui309.
  ///
  /// In zh, this message translates to:
  /// **'最近瀏覽'**
  String get ui309;

  /// No description provided for @ui310.
  ///
  /// In zh, this message translates to:
  /// **'推薦商品'**
  String get ui310;

  /// No description provided for @ui311.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有推薦商品'**
  String get ui311;

  /// No description provided for @ui312.
  ///
  /// In zh, this message translates to:
  /// **'加入收藏'**
  String get ui312;

  /// No description provided for @ui313.
  ///
  /// In zh, this message translates to:
  /// **'移除收藏'**
  String get ui313;

  /// No description provided for @ui314.
  ///
  /// In zh, this message translates to:
  /// **'登入後才能收藏'**
  String get ui314;

  /// No description provided for @ui315.
  ///
  /// In zh, this message translates to:
  /// **'登入後才能設定商品提醒'**
  String get ui315;

  /// No description provided for @ui316.
  ///
  /// In zh, this message translates to:
  /// **'到貨／開賣提醒'**
  String get ui316;

  /// No description provided for @ui317.
  ///
  /// In zh, this message translates to:
  /// **'前往登入'**
  String get ui317;

  /// No description provided for @ui318.
  ///
  /// In zh, this message translates to:
  /// **'補貨'**
  String get ui318;

  /// No description provided for @ui319.
  ///
  /// In zh, this message translates to:
  /// **'開放預購'**
  String get ui319;

  /// No description provided for @ui320.
  ///
  /// In zh, this message translates to:
  /// **'預購即將截止'**
  String get ui320;

  /// No description provided for @ui321.
  ///
  /// In zh, this message translates to:
  /// **'發售'**
  String get ui321;

  /// No description provided for @ui322.
  ///
  /// In zh, this message translates to:
  /// **'商品提醒'**
  String get ui322;

  /// No description provided for @ui323.
  ///
  /// In zh, this message translates to:
  /// **'儲存提醒'**
  String get ui323;

  /// No description provided for @ui324.
  ///
  /// In zh, this message translates to:
  /// **'請至少選擇一種提醒'**
  String get ui324;

  /// No description provided for @ui325.
  ///
  /// In zh, this message translates to:
  /// **'尚無評價'**
  String get ui325;

  /// No description provided for @ui326.
  ///
  /// In zh, this message translates to:
  /// **'{p0} / 5（{p1} 則評價）'**
  String ui326(String p0, String p1);

  /// No description provided for @ui327.
  ///
  /// In zh, this message translates to:
  /// **'商品評價'**
  String get ui327;

  /// No description provided for @ui328.
  ///
  /// In zh, this message translates to:
  /// **'概念展示商品不開放評價'**
  String get ui328;

  /// No description provided for @ui329.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 星：{p1} 則'**
  String ui329(String p0, String p1);

  /// No description provided for @ui330.
  ///
  /// In zh, this message translates to:
  /// **'撰寫／編輯我的評價'**
  String get ui330;

  /// No description provided for @ui331.
  ///
  /// In zh, this message translates to:
  /// **'登入後評價、投票或檢舉'**
  String get ui331;

  /// No description provided for @ui332.
  ///
  /// In zh, this message translates to:
  /// **'沒有更多評價'**
  String get ui332;

  /// No description provided for @ui333.
  ///
  /// In zh, this message translates to:
  /// **'上一頁評價'**
  String get ui333;

  /// No description provided for @ui334.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0} 頁'**
  String ui334(String p0);

  /// No description provided for @ui335.
  ///
  /// In zh, this message translates to:
  /// **'下一頁評價'**
  String get ui335;

  /// No description provided for @ui336.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 星 · {p1}'**
  String ui336(String p0, String p1);

  /// No description provided for @ui337.
  ///
  /// In zh, this message translates to:
  /// **'已購買'**
  String get ui337;

  /// No description provided for @ui338.
  ///
  /// In zh, this message translates to:
  /// **'評價圖片 {p0}'**
  String ui338(String p0);

  /// No description provided for @ui339.
  ///
  /// In zh, this message translates to:
  /// **'圖片暫時無法讀取'**
  String get ui339;

  /// No description provided for @ui340.
  ///
  /// In zh, this message translates to:
  /// **'商家回覆'**
  String get ui340;

  /// No description provided for @ui341.
  ///
  /// In zh, this message translates to:
  /// **'有幫助：{p0}'**
  String ui341(String p0);

  /// No description provided for @ui342.
  ///
  /// In zh, this message translates to:
  /// **'有幫助'**
  String get ui342;

  /// No description provided for @ui343.
  ///
  /// In zh, this message translates to:
  /// **'撤回有幫助'**
  String get ui343;

  /// No description provided for @ui344.
  ///
  /// In zh, this message translates to:
  /// **'檢舉'**
  String get ui344;

  /// No description provided for @ui345.
  ///
  /// In zh, this message translates to:
  /// **'評價功能尚未開放'**
  String get ui345;

  /// No description provided for @ui346.
  ///
  /// In zh, this message translates to:
  /// **'伺服器未接受操作'**
  String get ui346;

  /// No description provided for @ui347.
  ///
  /// In zh, this message translates to:
  /// **'請重新登入'**
  String get ui347;

  /// No description provided for @ui348.
  ///
  /// In zh, this message translates to:
  /// **'資料已更新，請重新核對'**
  String get ui348;

  /// No description provided for @ui349.
  ///
  /// In zh, this message translates to:
  /// **'找不到資料'**
  String get ui349;

  /// No description provided for @ui350.
  ///
  /// In zh, this message translates to:
  /// **'請檢查輸入內容'**
  String get ui350;

  /// No description provided for @ui351.
  ///
  /// In zh, this message translates to:
  /// **'此操作目前無法使用'**
  String get ui351;

  /// No description provided for @ui352.
  ///
  /// In zh, this message translates to:
  /// **'連線失敗，請稍後重試'**
  String get ui352;

  /// No description provided for @ui353.
  ///
  /// In zh, this message translates to:
  /// **'請稍後再試'**
  String get ui353;

  /// No description provided for @ui354.
  ///
  /// In zh, this message translates to:
  /// **'請先登入'**
  String get ui354;

  /// No description provided for @ui355.
  ///
  /// In zh, this message translates to:
  /// **'本機已登出，伺服器撤銷尚未確認'**
  String get ui355;

  /// No description provided for @ui356.
  ///
  /// In zh, this message translates to:
  /// **'請先核對上一筆操作'**
  String get ui356;

  /// No description provided for @ui357.
  ///
  /// In zh, this message translates to:
  /// **'此操作請先重讀核對'**
  String get ui357;

  /// No description provided for @ui358.
  ///
  /// In zh, this message translates to:
  /// **'請使用原帳號核對'**
  String get ui358;

  /// No description provided for @ui359.
  ///
  /// In zh, this message translates to:
  /// **'選擇優惠券（最多 3 張）'**
  String get ui359;

  /// No description provided for @ui360.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有可用優惠券'**
  String get ui360;

  /// No description provided for @ui361.
  ///
  /// In zh, this message translates to:
  /// **'最多選擇 3 張優惠券'**
  String get ui361;

  /// No description provided for @ui362.
  ///
  /// In zh, this message translates to:
  /// **'套用優惠券'**
  String get ui362;

  /// No description provided for @missingTranslation.
  ///
  /// In zh, this message translates to:
  /// **'此內容尚未提供{language}版本，以下為繁體中文'**
  String missingTranslation(String language);

  /// No description provided for @english.
  ///
  /// In zh, this message translates to:
  /// **'英文'**
  String get english;

  /// No description provided for @japanese.
  ///
  /// In zh, this message translates to:
  /// **'日文'**
  String get japanese;

  /// No description provided for @extra0.
  ///
  /// In zh, this message translates to:
  /// **'通知（{p0} 則未讀）'**
  String extra0(String p0);

  /// No description provided for @extra1.
  ///
  /// In zh, this message translates to:
  /// **'尚未訂閱商品提醒'**
  String get extra1;

  /// No description provided for @extra2.
  ///
  /// In zh, this message translates to:
  /// **'已訂閱：{p0}'**
  String extra2(String p0);

  /// No description provided for @extra3.
  ///
  /// In zh, this message translates to:
  /// **'宅配'**
  String get extra3;

  /// No description provided for @extra4.
  ///
  /// In zh, this message translates to:
  /// **'超商取貨'**
  String get extra4;

  /// No description provided for @extra5.
  ///
  /// In zh, this message translates to:
  /// **'（無法下單）'**
  String get extra5;

  /// No description provided for @extra6.
  ///
  /// In zh, this message translates to:
  /// **'第 {p0}／{p1} 張'**
  String extra6(String p0, String p1);

  /// No description provided for @extra7.
  ///
  /// In zh, this message translates to:
  /// **'優惠券'**
  String get extra7;

  /// No description provided for @flow0.
  ///
  /// In zh, this message translates to:
  /// **'優惠僅適用於購物車結帳；直接購買／直接預購不適用優惠，請先加入購物車。'**
  String get flow0;

  /// No description provided for @flow1.
  ///
  /// In zh, this message translates to:
  /// **'檢舉評價'**
  String get flow1;

  /// No description provided for @flow2.
  ///
  /// In zh, this message translates to:
  /// **'檢舉原因'**
  String get flow2;

  /// No description provided for @flow3.
  ///
  /// In zh, this message translates to:
  /// **'補充說明（選填）'**
  String get flow3;

  /// No description provided for @flow4.
  ///
  /// In zh, this message translates to:
  /// **'送出檢舉'**
  String get flow4;

  /// No description provided for @flow5.
  ///
  /// In zh, this message translates to:
  /// **'垃圾訊息'**
  String get flow5;

  /// No description provided for @flow6.
  ///
  /// In zh, this message translates to:
  /// **'辱罵攻擊'**
  String get flow6;

  /// No description provided for @flow7.
  ///
  /// In zh, this message translates to:
  /// **'不適當內容'**
  String get flow7;

  /// No description provided for @flow8.
  ///
  /// In zh, this message translates to:
  /// **'本頁僅提供繁體中文版本，以中文為準'**
  String get flow8;

  /// No description provided for @modelSizeUnknown.
  ///
  /// In zh, this message translates to:
  /// **'大小待確認'**
  String get modelSizeUnknown;

  /// No description provided for @modelSize.
  ///
  /// In zh, this message translates to:
  /// **'約 {p0} MB'**
  String modelSize(String p0);

  /// No description provided for @offerScope.
  ///
  /// In zh, this message translates to:
  /// **'適用範圍：{p0}'**
  String offerScope(String p0);

  /// No description provided for @offerStockPreorder.
  ///
  /// In zh, this message translates to:
  /// **'現貨與預購'**
  String get offerStockPreorder;

  /// No description provided for @offerRules.
  ///
  /// In zh, this message translates to:
  /// **'依活動規則'**
  String get offerRules;

  /// No description provided for @offerNewMember.
  ///
  /// In zh, this message translates to:
  /// **'限尚無已付款訂單的新會員'**
  String get offerNewMember;

  /// No description provided for @offerAmount.
  ///
  /// In zh, this message translates to:
  /// **'折抵 {p0}'**
  String offerAmount(String p0);

  /// No description provided for @offerPercent.
  ///
  /// In zh, this message translates to:
  /// **'折抵 {p0}%'**
  String offerPercent(String p0);

  /// No description provided for @offerFreeShipping.
  ///
  /// In zh, this message translates to:
  /// **'免運優惠'**
  String get offerFreeShipping;

  /// No description provided for @offerMinimum.
  ///
  /// In zh, this message translates to:
  /// **'最低消費 {p0}'**
  String offerMinimum(String p0);

  /// No description provided for @offerMaximum.
  ///
  /// In zh, this message translates to:
  /// **'最高折抵 {p0}'**
  String offerMaximum(String p0);

  /// No description provided for @offerExpiry.
  ///
  /// In zh, this message translates to:
  /// **'有效至 {p0}'**
  String offerExpiry(String p0);

  /// No description provided for @offerEnd.
  ///
  /// In zh, this message translates to:
  /// **'活動至 {p0}'**
  String offerEnd(String p0);

  /// No description provided for @offerQuoteNotice.
  ///
  /// In zh, this message translates to:
  /// **'適用商品、資格與實際折抵以結帳報價為準。'**
  String get offerQuoteNotice;

  /// No description provided for @ui363.
  ///
  /// In zh, this message translates to:
  /// **'IP 只顯示前段，裝置名稱為粗略判斷。'**
  String get ui363;

  /// No description provided for @ui364.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get ui364;

  /// No description provided for @ui365.
  ///
  /// In zh, this message translates to:
  /// **'個人資料已準備好，可在 7 天內下載。'**
  String get ui365;

  /// No description provided for @ui366.
  ///
  /// In zh, this message translates to:
  /// **'停用'**
  String get ui366;

  /// No description provided for @ui367.
  ///
  /// In zh, this message translates to:
  /// **'停用雙因素驗證'**
  String get ui367;

  /// No description provided for @ui368.
  ///
  /// In zh, this message translates to:
  /// **'備用碼（只顯示這一次）'**
  String get ui368;

  /// No description provided for @ui369.
  ///
  /// In zh, this message translates to:
  /// **'儲存'**
  String get ui369;

  /// No description provided for @ui370.
  ///
  /// In zh, this message translates to:
  /// **'冷靜期至'**
  String get ui370;

  /// No description provided for @ui371.
  ///
  /// In zh, this message translates to:
  /// **'冷靜期／待審核'**
  String get ui371;

  /// No description provided for @ui372.
  ///
  /// In zh, this message translates to:
  /// **'剩餘備用碼'**
  String get ui372;

  /// No description provided for @ui373.
  ///
  /// In zh, this message translates to:
  /// **'匯出個人資料'**
  String get ui373;

  /// No description provided for @ui374.
  ///
  /// In zh, this message translates to:
  /// **'匯出檔請在網站「隱私與個人資料」頁下載。'**
  String get ui374;

  /// No description provided for @ui375.
  ///
  /// In zh, this message translates to:
  /// **'取消刪除申請'**
  String get ui375;

  /// No description provided for @ui376.
  ///
  /// In zh, this message translates to:
  /// **'可下載'**
  String get ui376;

  /// No description provided for @ui377.
  ///
  /// In zh, this message translates to:
  /// **'同意接收促銷 Email'**
  String get ui377;

  /// No description provided for @ui378.
  ///
  /// In zh, this message translates to:
  /// **'同意接收促銷推播'**
  String get ui378;

  /// No description provided for @ui379.
  ///
  /// In zh, this message translates to:
  /// **'啟用雙因素驗證'**
  String get ui379;

  /// No description provided for @ui380.
  ///
  /// In zh, this message translates to:
  /// **'嘗試次數過多，請稍後再試'**
  String get ui380;

  /// No description provided for @ui381.
  ///
  /// In zh, this message translates to:
  /// **'在驗證 App（如 Google Authenticator、1Password）新增帳號，輸入下方金鑰。'**
  String get ui381;

  /// No description provided for @ui382.
  ///
  /// In zh, this message translates to:
  /// **'密碼已變更'**
  String get ui382;

  /// No description provided for @ui383.
  ///
  /// In zh, this message translates to:
  /// **'尚無紀錄。'**
  String get ui383;

  /// No description provided for @ui384.
  ///
  /// In zh, this message translates to:
  /// **'已刪除'**
  String get ui384;

  /// No description provided for @ui385.
  ///
  /// In zh, this message translates to:
  /// **'已取消'**
  String get ui385;

  /// No description provided for @ui386.
  ///
  /// In zh, this message translates to:
  /// **'已取消刪除申請。'**
  String get ui386;

  /// No description provided for @ui387.
  ///
  /// In zh, this message translates to:
  /// **'已收到刪除申請。7 天冷靜期內可以取消。'**
  String get ui387;

  /// No description provided for @ui388.
  ///
  /// In zh, this message translates to:
  /// **'已核准，等待執行'**
  String get ui388;

  /// No description provided for @ui389.
  ///
  /// In zh, this message translates to:
  /// **'已過期'**
  String get ui389;

  /// No description provided for @ui390.
  ///
  /// In zh, this message translates to:
  /// **'已駁回'**
  String get ui390;

  /// No description provided for @ui391.
  ///
  /// In zh, this message translates to:
  /// **'帳號安全'**
  String get ui391;

  /// No description provided for @ui392.
  ///
  /// In zh, this message translates to:
  /// **'我了解刪除後無法復原'**
  String get ui392;

  /// No description provided for @ui393.
  ///
  /// In zh, this message translates to:
  /// **'我已保存'**
  String get ui393;

  /// No description provided for @ui394.
  ///
  /// In zh, this message translates to:
  /// **'手機遺失時，可用備用碼登入，每組只能用一次。'**
  String get ui394;

  /// No description provided for @ui395.
  ///
  /// In zh, this message translates to:
  /// **'新裝置登入'**
  String get ui395;

  /// No description provided for @ui396.
  ///
  /// In zh, this message translates to:
  /// **'此功能目前未開放。如需匯出或刪除個人資料，請聯絡客服。'**
  String get ui396;

  /// No description provided for @ui397.
  ///
  /// In zh, this message translates to:
  /// **'此帳號已啟用雙因素驗證，請輸入驗證 App 的 6 位數驗證碼，或一組備用碼。'**
  String get ui397;

  /// No description provided for @ui398.
  ///
  /// In zh, this message translates to:
  /// **'產生一份 JSON 檔，包含會員資料、地址、訂單、點數、評價與設定。每 24 小時可匯出一次，檔案保留 7 天。'**
  String get ui398;

  /// No description provided for @ui399.
  ///
  /// In zh, this message translates to:
  /// **'產生匯出檔'**
  String get ui399;

  /// No description provided for @ui400.
  ///
  /// In zh, this message translates to:
  /// **'申請刪除帳號'**
  String get ui400;

  /// No description provided for @ui401.
  ///
  /// In zh, this message translates to:
  /// **'申請後有 7 天冷靜期，期間可以取消。審核通過且沒有未完成的訂單後，帳號會被停用並移除可識別的個人資料；訂單與付款紀錄依法保留一段期間後再匿名化。'**
  String get ui401;

  /// No description provided for @ui402.
  ///
  /// In zh, this message translates to:
  /// **'登入嘗試過多，暫時鎖定'**
  String get ui402;

  /// No description provided for @ui403.
  ///
  /// In zh, this message translates to:
  /// **'登出'**
  String get ui403;

  /// No description provided for @ui404.
  ///
  /// In zh, this message translates to:
  /// **'登出其他所有裝置'**
  String get ui404;

  /// No description provided for @ui405.
  ///
  /// In zh, this message translates to:
  /// **'登出其他裝置'**
  String get ui405;

  /// No description provided for @ui406.
  ///
  /// In zh, this message translates to:
  /// **'目前狀態'**
  String get ui406;

  /// No description provided for @ui407.
  ///
  /// In zh, this message translates to:
  /// **'目前裝置'**
  String get ui407;

  /// No description provided for @ui408.
  ///
  /// In zh, this message translates to:
  /// **'確認啟用'**
  String get ui408;

  /// No description provided for @ui409.
  ///
  /// In zh, this message translates to:
  /// **'行銷訊息設定已更新。'**
  String get ui409;

  /// No description provided for @ui410.
  ///
  /// In zh, this message translates to:
  /// **'複製備用碼'**
  String get ui410;

  /// No description provided for @ui411.
  ///
  /// In zh, this message translates to:
  /// **'複製金鑰'**
  String get ui411;

  /// No description provided for @ui412.
  ///
  /// In zh, this message translates to:
  /// **'訂單、預購與帳號安全通知不受此設定影響。'**
  String get ui412;

  /// No description provided for @ui413.
  ///
  /// In zh, this message translates to:
  /// **'請輸入 6 位數驗證碼'**
  String get ui413;

  /// No description provided for @ui414.
  ///
  /// In zh, this message translates to:
  /// **'請輸入驗證碼或備用碼'**
  String get ui414;

  /// No description provided for @ui415.
  ///
  /// In zh, this message translates to:
  /// **'重新產生'**
  String get ui415;

  /// No description provided for @ui416.
  ///
  /// In zh, this message translates to:
  /// **'重新產生備用碼'**
  String get ui416;

  /// No description provided for @ui417.
  ///
  /// In zh, this message translates to:
  /// **'隱私與個人資料'**
  String get ui417;

  /// No description provided for @ui418.
  ///
  /// In zh, this message translates to:
  /// **'雙因素驗證'**
  String get ui418;

  /// No description provided for @ui419.
  ///
  /// In zh, this message translates to:
  /// **'雙因素驗證目前未開放。'**
  String get ui419;

  /// No description provided for @ui420.
  ///
  /// In zh, this message translates to:
  /// **'需先完成'**
  String get ui420;

  /// No description provided for @ui421.
  ///
  /// In zh, this message translates to:
  /// **'驗證碼不正確或已過期，請重新登入'**
  String get ui421;

  /// No description provided for @ui422.
  ///
  /// In zh, this message translates to:
  /// **'訂單與購物'**
  String get ui422;

  /// No description provided for @ui423.
  ///
  /// In zh, this message translates to:
  /// **'會員權益'**
  String get ui423;

  /// No description provided for @ui424.
  ///
  /// In zh, this message translates to:
  /// **'通知與服務'**
  String get ui424;

  /// No description provided for @ui425.
  ///
  /// In zh, this message translates to:
  /// **'帳號與隱私'**
  String get ui425;

  /// No description provided for @ui426.
  ///
  /// In zh, this message translates to:
  /// **'出貨單已變更'**
  String get ui426;

  /// No description provided for @ui427.
  ///
  /// In zh, this message translates to:
  /// **'現貨 {p0} × {p1}'**
  String ui427(String p0, String p1);

  /// No description provided for @ui428.
  ///
  /// In zh, this message translates to:
  /// **'預購 {p0}（{p1}）× {p2}'**
  String ui428(String p0, String p1, String p2);

  /// No description provided for @ui429.
  ///
  /// In zh, this message translates to:
  /// **'個人化：{p0}'**
  String ui429(String p0);

  /// No description provided for @ui430.
  ///
  /// In zh, this message translates to:
  /// **'開'**
  String get ui430;

  /// No description provided for @ui431.
  ///
  /// In zh, this message translates to:
  /// **'關'**
  String get ui431;

  /// No description provided for @ui432.
  ///
  /// In zh, this message translates to:
  /// **'生日：{p0}\n我的推薦碼：{p1}\n可填寫推薦碼：{p2}\n{p3}'**
  String ui432(String p0, String p1, String p2, String p3);

  /// No description provided for @ui433.
  ///
  /// In zh, this message translates to:
  /// **'尚未產生'**
  String get ui433;

  /// No description provided for @ui434.
  ///
  /// In zh, this message translates to:
  /// **'原填寫推薦碼：{p0}\n若目前已無法填寫，請勿再送出；結果有疑問請聯絡客服。'**
  String ui434(String p0);

  /// No description provided for @ui435.
  ///
  /// In zh, this message translates to:
  /// **'目前收藏商品：{p0}'**
  String ui435(String p0);

  /// No description provided for @ui436.
  ///
  /// In zh, this message translates to:
  /// **'未讀通知：{p0} 則'**
  String ui436(String p0);

  /// No description provided for @ui437.
  ///
  /// In zh, this message translates to:
  /// **'暱稱功能已停用，這筆修改不會再送出。\nEmail：{p0}\n手機：{p1}'**
  String ui437(String p0, String p1);

  /// No description provided for @ui438.
  ///
  /// In zh, this message translates to:
  /// **'API 位址需為 HTTPS，並以 /figura/api/ 結尾'**
  String get ui438;

  /// No description provided for @ui439.
  ///
  /// In zh, this message translates to:
  /// **'無法取得操作驗證，請稍後重試'**
  String get ui439;

  /// No description provided for @ui440.
  ///
  /// In zh, this message translates to:
  /// **'待確認'**
  String get ui440;

  /// No description provided for @ui441.
  ///
  /// In zh, this message translates to:
  /// **'等待付款'**
  String get ui441;

  /// No description provided for @ui442.
  ///
  /// In zh, this message translates to:
  /// **'已付款'**
  String get ui442;

  /// No description provided for @ui443.
  ///
  /// In zh, this message translates to:
  /// **'已逾期'**
  String get ui443;

  /// No description provided for @ui444.
  ///
  /// In zh, this message translates to:
  /// **'已退款'**
  String get ui444;

  /// No description provided for @ui445.
  ///
  /// In zh, this message translates to:
  /// **'等待出貨'**
  String get ui445;

  /// No description provided for @ui446.
  ///
  /// In zh, this message translates to:
  /// **'已出貨'**
  String get ui446;

  /// No description provided for @ui447.
  ///
  /// In zh, this message translates to:
  /// **'已送達'**
  String get ui447;

  /// No description provided for @ui448.
  ///
  /// In zh, this message translates to:
  /// **'等待到貨'**
  String get ui448;

  /// No description provided for @ui449.
  ///
  /// In zh, this message translates to:
  /// **'已到貨並分配'**
  String get ui449;

  /// No description provided for @ui450.
  ///
  /// In zh, this message translates to:
  /// **'等待模擬結果'**
  String get ui450;

  /// No description provided for @ui451.
  ///
  /// In zh, this message translates to:
  /// **'付款成功'**
  String get ui451;

  /// No description provided for @ui452.
  ///
  /// In zh, this message translates to:
  /// **'付款失敗'**
  String get ui452;

  /// No description provided for @ui453.
  ///
  /// In zh, this message translates to:
  /// **'待人工核對'**
  String get ui453;

  /// No description provided for @ui454.
  ///
  /// In zh, this message translates to:
  /// **'已申請'**
  String get ui454;

  /// No description provided for @ui455.
  ///
  /// In zh, this message translates to:
  /// **'已驗收'**
  String get ui455;

  /// No description provided for @ui456.
  ///
  /// In zh, this message translates to:
  /// **'已拒絕'**
  String get ui456;

  /// No description provided for @ui457.
  ///
  /// In zh, this message translates to:
  /// **'已啟用：登入時除了密碼，還需要驗證 App 產生的 6 位數驗證碼。'**
  String get ui457;

  /// No description provided for @ui458.
  ///
  /// In zh, this message translates to:
  /// **'未啟用。啟用後，登入時除了密碼還需要驗證碼，帳號更安全。'**
  String get ui458;

  /// No description provided for @ui459.
  ///
  /// In zh, this message translates to:
  /// **'請輸入目前密碼'**
  String get ui459;

  /// No description provided for @ui460.
  ///
  /// In zh, this message translates to:
  /// **'輸入 App 顯示的 6 位數驗證碼'**
  String get ui460;

  /// No description provided for @ui461.
  ///
  /// In zh, this message translates to:
  /// **'目前密碼'**
  String get ui461;

  /// No description provided for @ui462.
  ///
  /// In zh, this message translates to:
  /// **'驗證碼或備用碼'**
  String get ui462;

  /// No description provided for @ui463.
  ///
  /// In zh, this message translates to:
  /// **'輸入 6 位數驗證碼'**
  String get ui463;

  /// No description provided for @ui464.
  ///
  /// In zh, this message translates to:
  /// **'登入中的裝置'**
  String get ui464;

  /// No description provided for @ui465.
  ///
  /// In zh, this message translates to:
  /// **'最近的安全紀錄'**
  String get ui465;

  /// No description provided for @ui466.
  ///
  /// In zh, this message translates to:
  /// **'行銷訊息'**
  String get ui466;

  /// No description provided for @ui467.
  ///
  /// In zh, this message translates to:
  /// **'刪除帳號'**
  String get ui467;

  /// No description provided for @ui468.
  ///
  /// In zh, this message translates to:
  /// **'原因（選填）'**
  String get ui468;

  /// No description provided for @ui469.
  ///
  /// In zh, this message translates to:
  /// **'驗證碼'**
  String get ui469;

  /// No description provided for @ui470.
  ///
  /// In zh, this message translates to:
  /// **'驗證中…'**
  String get ui470;

  /// No description provided for @ui471.
  ///
  /// In zh, this message translates to:
  /// **'驗證並登入'**
  String get ui471;

  /// No description provided for @ui472.
  ///
  /// In zh, this message translates to:
  /// **'此 App 版本尚未啟用推播；目前推播服務僅為模擬，不會實際送出通知。'**
  String get ui472;

  /// No description provided for @ui473.
  ///
  /// In zh, this message translates to:
  /// **'未提供'**
  String get ui473;

  /// No description provided for @ui474.
  ///
  /// In zh, this message translates to:
  /// **'啟用'**
  String get ui474;

  /// No description provided for @ui475.
  ///
  /// In zh, this message translates to:
  /// **'已停用'**
  String get ui475;

  /// No description provided for @ui476.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 綁定於 {p1}'**
  String ui476(String p0, String p1);

  /// No description provided for @ui477.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有推播裝置'**
  String get ui477;

  /// No description provided for @ui478.
  ///
  /// In zh, this message translates to:
  /// **'移除裝置'**
  String get ui478;

  /// No description provided for @ui479.
  ///
  /// In zh, this message translates to:
  /// **'解除綁定前需重新驗證密碼，且至少保留一種登入方式。'**
  String get ui479;

  /// No description provided for @ui480.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有綁定第三方帳號'**
  String get ui480;

  /// No description provided for @ui481.
  ///
  /// In zh, this message translates to:
  /// **'綁定於 {p0}'**
  String ui481(String p0);

  /// No description provided for @ui482.
  ///
  /// In zh, this message translates to:
  /// **'解除綁定'**
  String get ui482;

  /// No description provided for @ui483.
  ///
  /// In zh, this message translates to:
  /// **'請使用原帳號操作'**
  String get ui483;

  /// No description provided for @ui484.
  ///
  /// In zh, this message translates to:
  /// **'密碼不正確'**
  String get ui484;

  /// No description provided for @ui485.
  ///
  /// In zh, this message translates to:
  /// **'嘗試次數過多，請 10 分鐘後再試'**
  String get ui485;

  /// No description provided for @ui486.
  ///
  /// In zh, this message translates to:
  /// **'至少保留一種登入方式'**
  String get ui486;

  /// No description provided for @ui487.
  ///
  /// In zh, this message translates to:
  /// **'解除 {p0} 綁定？'**
  String ui487(String p0);

  /// No description provided for @ui488.
  ///
  /// In zh, this message translates to:
  /// **'解除後無法再用此第三方帳號登入。請輸入目前密碼確認。'**
  String get ui488;

  /// No description provided for @ui489.
  ///
  /// In zh, this message translates to:
  /// **'確認解除綁定'**
  String get ui489;

  /// No description provided for @ui490.
  ///
  /// In zh, this message translates to:
  /// **'個人化用於最近瀏覽與推薦；關閉時會立即清除瀏覽紀錄，且不再記錄。'**
  String get ui490;

  /// No description provided for @ui491.
  ///
  /// In zh, this message translates to:
  /// **'個人化'**
  String get ui491;

  /// No description provided for @ui492.
  ///
  /// In zh, this message translates to:
  /// **'個人化已關閉，不會記錄瀏覽紀錄'**
  String get ui492;

  /// No description provided for @ui493.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有瀏覽紀錄'**
  String get ui493;

  /// No description provided for @ui494.
  ///
  /// In zh, this message translates to:
  /// **'清除全部瀏覽紀錄'**
  String get ui494;

  /// No description provided for @ui495.
  ///
  /// In zh, this message translates to:
  /// **'預購截止'**
  String get ui495;

  /// No description provided for @ui496.
  ///
  /// In zh, this message translates to:
  /// **'預估到貨'**
  String get ui496;

  /// No description provided for @ui497.
  ///
  /// In zh, this message translates to:
  /// **'商品時程'**
  String get ui497;

  /// No description provided for @ui498.
  ///
  /// In zh, this message translates to:
  /// **'上個月'**
  String get ui498;

  /// No description provided for @ui499.
  ///
  /// In zh, this message translates to:
  /// **'下個月'**
  String get ui499;

  /// No description provided for @ui500.
  ///
  /// In zh, this message translates to:
  /// **'本月沒有發售或預購時程'**
  String get ui500;

  /// No description provided for @ui501.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（日期未定）'**
  String ui501(String p0);

  /// No description provided for @ui502.
  ///
  /// In zh, this message translates to:
  /// **'（預估）'**
  String get ui502;

  /// No description provided for @ui503.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有收藏商品'**
  String get ui503;

  /// No description provided for @ui504.
  ///
  /// In zh, this message translates to:
  /// **'價格待確認'**
  String get ui504;

  /// No description provided for @ui505.
  ///
  /// In zh, this message translates to:
  /// **'訂單通知'**
  String get ui505;

  /// No description provided for @ui506.
  ///
  /// In zh, this message translates to:
  /// **'預購通知'**
  String get ui506;

  /// No description provided for @ui507.
  ///
  /// In zh, this message translates to:
  /// **'站內通知'**
  String get ui507;

  /// No description provided for @ui508.
  ///
  /// In zh, this message translates to:
  /// **'推播'**
  String get ui508;

  /// No description provided for @ui509.
  ///
  /// In zh, this message translates to:
  /// **'版本：{p0}'**
  String ui509(String p0);

  /// No description provided for @ui510.
  ///
  /// In zh, this message translates to:
  /// **'可依類別設定通知管道；訂單及預購的站內通知固定開啟。優惠活動預設關閉。'**
  String get ui510;

  /// No description provided for @ui511.
  ///
  /// In zh, this message translates to:
  /// **'需先驗證 Email 才能收到 Email 通知'**
  String get ui511;

  /// No description provided for @ui512.
  ///
  /// In zh, this message translates to:
  /// **'目前為測試環境，Email 不會實際寄出'**
  String get ui512;

  /// No description provided for @ui513.
  ///
  /// In zh, this message translates to:
  /// **'此 App 版本尚未啟用推播；目前推播服務僅為模擬。'**
  String get ui513;

  /// No description provided for @ui514.
  ///
  /// In zh, this message translates to:
  /// **'固定開啟'**
  String get ui514;

  /// No description provided for @ui515.
  ///
  /// In zh, this message translates to:
  /// **'設定已在其他裝置變更'**
  String get ui515;

  /// No description provided for @ui516.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get ui516;

  /// No description provided for @ui517.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有通知'**
  String get ui517;

  /// No description provided for @ui518.
  ///
  /// In zh, this message translates to:
  /// **'全部標為已讀'**
  String get ui518;

  /// No description provided for @ui519.
  ///
  /// In zh, this message translates to:
  /// **'個人發票'**
  String get ui519;

  /// No description provided for @ui520.
  ///
  /// In zh, this message translates to:
  /// **'公司發票'**
  String get ui520;

  /// No description provided for @ui521.
  ///
  /// In zh, this message translates to:
  /// **'捐贈發票'**
  String get ui521;

  /// No description provided for @ui522.
  ///
  /// In zh, this message translates to:
  /// **'不使用載具'**
  String get ui522;

  /// No description provided for @ui523.
  ///
  /// In zh, this message translates to:
  /// **'手機條碼'**
  String get ui523;

  /// No description provided for @ui524.
  ///
  /// In zh, this message translates to:
  /// **'自然人憑證'**
  String get ui524;

  /// No description provided for @ui525.
  ///
  /// In zh, this message translates to:
  /// **'會員載具'**
  String get ui525;

  /// No description provided for @ui526.
  ///
  /// In zh, this message translates to:
  /// **'模擬發票，非政府核發電子發票'**
  String get ui526;

  /// No description provided for @ui527.
  ///
  /// In zh, this message translates to:
  /// **'發票類型待確認'**
  String get ui527;

  /// No description provided for @ui528.
  ///
  /// In zh, this message translates to:
  /// **'載具待確認'**
  String get ui528;

  /// No description provided for @ui529.
  ///
  /// In zh, this message translates to:
  /// **'載具號碼：{p0}'**
  String ui529(String p0);

  /// No description provided for @ui530.
  ///
  /// In zh, this message translates to:
  /// **'統一編號：{p0}'**
  String ui530(String p0);

  /// No description provided for @ui531.
  ///
  /// In zh, this message translates to:
  /// **'公司抬頭：{p0}'**
  String ui531(String p0);

  /// No description provided for @ui532.
  ///
  /// In zh, this message translates to:
  /// **'捐贈碼：{p0}'**
  String ui532(String p0);

  /// No description provided for @ui533.
  ///
  /// In zh, this message translates to:
  /// **'手機條碼須為 / 加 7 碼大寫英數字或 + - .'**
  String get ui533;

  /// No description provided for @ui534.
  ///
  /// In zh, this message translates to:
  /// **'自然人憑證須為 2 個大寫英文字母加 14 位數字'**
  String get ui534;

  /// No description provided for @ui535.
  ///
  /// In zh, this message translates to:
  /// **'會員載具只能使用本人會員編號'**
  String get ui535;

  /// No description provided for @ui536.
  ///
  /// In zh, this message translates to:
  /// **'若啟用自動開立，會依付款完成時的設定開立；預購訂金制於付清尾款時開立。已開立的發票保留原設定。'**
  String get ui536;

  /// No description provided for @ui537.
  ///
  /// In zh, this message translates to:
  /// **'發票類型'**
  String get ui537;

  /// No description provided for @ui538.
  ///
  /// In zh, this message translates to:
  /// **'載具類型'**
  String get ui538;

  /// No description provided for @ui539.
  ///
  /// In zh, this message translates to:
  /// **'載具號碼'**
  String get ui539;

  /// No description provided for @ui540.
  ///
  /// In zh, this message translates to:
  /// **'/ 加 7 碼大寫英數字或 + - .'**
  String get ui540;

  /// No description provided for @ui541.
  ///
  /// In zh, this message translates to:
  /// **'2 個大寫英文字母加 14 位數字'**
  String get ui541;

  /// No description provided for @ui542.
  ///
  /// In zh, this message translates to:
  /// **'公司發票須填有效統編與抬頭，不可混用載具或捐贈。'**
  String get ui542;

  /// No description provided for @ui543.
  ///
  /// In zh, this message translates to:
  /// **'統一編號'**
  String get ui543;

  /// No description provided for @ui544.
  ///
  /// In zh, this message translates to:
  /// **'8 位數字，須通過統編檢查碼規則'**
  String get ui544;

  /// No description provided for @ui545.
  ///
  /// In zh, this message translates to:
  /// **'請填寫有效的 8 碼統一編號（含檢查碼）'**
  String get ui545;

  /// No description provided for @ui546.
  ///
  /// In zh, this message translates to:
  /// **'公司抬頭'**
  String get ui546;

  /// No description provided for @ui547.
  ///
  /// In zh, this message translates to:
  /// **'必填，最多 120 字'**
  String get ui547;

  /// No description provided for @ui548.
  ///
  /// In zh, this message translates to:
  /// **'公司抬頭必填且最多 120 字'**
  String get ui548;

  /// No description provided for @ui549.
  ///
  /// In zh, this message translates to:
  /// **'捐贈發票不可混用載具。'**
  String get ui549;

  /// No description provided for @ui550.
  ///
  /// In zh, this message translates to:
  /// **'捐贈碼'**
  String get ui550;

  /// No description provided for @ui551.
  ///
  /// In zh, this message translates to:
  /// **'3–7 位數字'**
  String get ui551;

  /// No description provided for @ui552.
  ///
  /// In zh, this message translates to:
  /// **'捐贈碼須為 3–7 位數字'**
  String get ui552;

  /// No description provided for @ui553.
  ///
  /// In zh, this message translates to:
  /// **'儲存發票設定'**
  String get ui553;

  /// No description provided for @ui554.
  ///
  /// In zh, this message translates to:
  /// **'發票設定已變更，已重新讀取，請核對後再儲存'**
  String get ui554;

  /// No description provided for @ui555.
  ///
  /// In zh, this message translates to:
  /// **'發票設定已儲存'**
  String get ui555;

  /// No description provided for @ui556.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有發票'**
  String get ui556;

  /// No description provided for @ui557.
  ///
  /// In zh, this message translates to:
  /// **'模擬'**
  String get ui557;

  /// No description provided for @ui558.
  ///
  /// In zh, this message translates to:
  /// **'已開立'**
  String get ui558;

  /// No description provided for @ui559.
  ///
  /// In zh, this message translates to:
  /// **'已作廢'**
  String get ui559;

  /// No description provided for @ui560.
  ///
  /// In zh, this message translates to:
  /// **'狀態待確認'**
  String get ui560;

  /// No description provided for @ui561.
  ///
  /// In zh, this message translates to:
  /// **'預購訂單'**
  String get ui561;

  /// No description provided for @ui562.
  ///
  /// In zh, this message translates to:
  /// **'開立時間：{p0}'**
  String ui562(String p0);

  /// No description provided for @ui563.
  ///
  /// In zh, this message translates to:
  /// **'作廢時間：{p0}'**
  String ui563(String p0);

  /// No description provided for @ui564.
  ///
  /// In zh, this message translates to:
  /// **'發票金額（含稅）'**
  String get ui564;

  /// No description provided for @ui565.
  ///
  /// In zh, this message translates to:
  /// **'稅額'**
  String get ui565;

  /// No description provided for @ui566.
  ///
  /// In zh, this message translates to:
  /// **'累計折讓'**
  String get ui566;

  /// No description provided for @ui567.
  ///
  /// In zh, this message translates to:
  /// **'沒有折讓紀錄'**
  String get ui567;

  /// No description provided for @ui568.
  ///
  /// In zh, this message translates to:
  /// **'模擬折讓 {p0}'**
  String ui568(String p0);

  /// No description provided for @ui569.
  ///
  /// In zh, this message translates to:
  /// **'折讓時間：{p0}'**
  String ui569(String p0);

  /// No description provided for @ui570.
  ///
  /// In zh, this message translates to:
  /// **'消費回饋'**
  String get ui570;

  /// No description provided for @ui571.
  ///
  /// In zh, this message translates to:
  /// **'結帳折抵'**
  String get ui571;

  /// No description provided for @ui572.
  ///
  /// In zh, this message translates to:
  /// **'取消歸還'**
  String get ui572;

  /// No description provided for @ui573.
  ///
  /// In zh, this message translates to:
  /// **'退款歸還'**
  String get ui573;

  /// No description provided for @ui574.
  ///
  /// In zh, this message translates to:
  /// **'退款收回'**
  String get ui574;

  /// No description provided for @ui575.
  ///
  /// In zh, this message translates to:
  /// **'點數到期'**
  String get ui575;

  /// No description provided for @ui576.
  ///
  /// In zh, this message translates to:
  /// **'生日禮'**
  String get ui576;

  /// No description provided for @ui577.
  ///
  /// In zh, this message translates to:
  /// **'推薦獎勵'**
  String get ui577;

  /// No description provided for @ui578.
  ///
  /// In zh, this message translates to:
  /// **'人工調整'**
  String get ui578;

  /// No description provided for @ui579.
  ///
  /// In zh, this message translates to:
  /// **'會員點數功能尚未啟用，目前無法使用點數與購物金折抵。'**
  String get ui579;

  /// No description provided for @ui580.
  ///
  /// In zh, this message translates to:
  /// **'會員等級'**
  String get ui580;

  /// No description provided for @ui581.
  ///
  /// In zh, this message translates to:
  /// **'未分級'**
  String get ui581;

  /// No description provided for @ui582.
  ///
  /// In zh, this message translates to:
  /// **'等級有效至 {p0}'**
  String ui582(String p0);

  /// No description provided for @ui583.
  ///
  /// In zh, this message translates to:
  /// **'近 365 天淨消費：{p0}'**
  String ui583(String p0);

  /// No description provided for @ui584.
  ///
  /// In zh, this message translates to:
  /// **'消費回饋 {p0}% 點數'**
  String ui584(String p0);

  /// No description provided for @ui585.
  ///
  /// In zh, this message translates to:
  /// **'生日禮 {p0} 點'**
  String ui585(String p0);

  /// No description provided for @ui586.
  ///
  /// In zh, this message translates to:
  /// **'距離 {p0} 尚差 {p1}'**
  String ui586(String p0, String p1);

  /// No description provided for @ui587.
  ///
  /// In zh, this message translates to:
  /// **'目前已達最高等級'**
  String get ui587;

  /// No description provided for @ui588.
  ///
  /// In zh, this message translates to:
  /// **'1 點折 1 元'**
  String get ui588;

  /// No description provided for @ui589.
  ///
  /// In zh, this message translates to:
  /// **'30 天內將到期：{p0} 點'**
  String ui589(String p0);

  /// No description provided for @ui590.
  ///
  /// In zh, this message translates to:
  /// **'最近到期日：{p0}'**
  String ui590(String p0);

  /// No description provided for @ui591.
  ///
  /// In zh, this message translates to:
  /// **'購物金餘額'**
  String get ui591;

  /// No description provided for @ui592.
  ///
  /// In zh, this message translates to:
  /// **'購物金不會到期，不能儲值、提領或轉讓。'**
  String get ui592;

  /// No description provided for @ui593.
  ///
  /// In zh, this message translates to:
  /// **'生日'**
  String get ui593;

  /// No description provided for @ui594.
  ///
  /// In zh, this message translates to:
  /// **'生日只能設定一次，如需更正請聯絡客服。'**
  String get ui594;

  /// No description provided for @ui595.
  ///
  /// In zh, this message translates to:
  /// **'已設定生日：{p0}'**
  String ui595(String p0);

  /// No description provided for @ui596.
  ///
  /// In zh, this message translates to:
  /// **'生日（YYYY-MM-DD）'**
  String get ui596;

  /// No description provided for @ui597.
  ///
  /// In zh, this message translates to:
  /// **'設定生日'**
  String get ui597;

  /// No description provided for @ui598.
  ///
  /// In zh, this message translates to:
  /// **'生日已設定'**
  String get ui598;

  /// No description provided for @ui599.
  ///
  /// In zh, this message translates to:
  /// **'請輸入有效生日（YYYY-MM-DD）'**
  String get ui599;

  /// No description provided for @ui600.
  ///
  /// In zh, this message translates to:
  /// **'推薦好友'**
  String get ui600;

  /// No description provided for @ui601.
  ///
  /// In zh, this message translates to:
  /// **'我的推薦碼：{p0}'**
  String ui601(String p0);

  /// No description provided for @ui602.
  ///
  /// In zh, this message translates to:
  /// **'已複製推薦碼'**
  String get ui602;

  /// No description provided for @ui603.
  ///
  /// In zh, this message translates to:
  /// **'複製推薦碼'**
  String get ui603;

  /// No description provided for @ui604.
  ///
  /// In zh, this message translates to:
  /// **'產生我的推薦碼'**
  String get ui604;

  /// No description provided for @ui605.
  ///
  /// In zh, this message translates to:
  /// **'註冊 30 天內、首次付款前可填寫一次推薦碼，不能使用自己的碼。推薦獎勵於首次付款成功後發放。'**
  String get ui605;

  /// No description provided for @ui606.
  ///
  /// In zh, this message translates to:
  /// **'好友推薦碼'**
  String get ui606;

  /// No description provided for @ui607.
  ///
  /// In zh, this message translates to:
  /// **'套用推薦碼'**
  String get ui607;

  /// No description provided for @ui608.
  ///
  /// In zh, this message translates to:
  /// **'推薦碼格式不正確'**
  String get ui608;

  /// No description provided for @ui609.
  ///
  /// In zh, this message translates to:
  /// **'目前無法填寫推薦碼'**
  String get ui609;

  /// No description provided for @ui610.
  ///
  /// In zh, this message translates to:
  /// **'帳戶明細'**
  String get ui610;

  /// No description provided for @ui611.
  ///
  /// In zh, this message translates to:
  /// **'點數明細'**
  String get ui611;

  /// No description provided for @ui612.
  ///
  /// In zh, this message translates to:
  /// **'購物金明細'**
  String get ui612;

  /// No description provided for @ui613.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有帳戶明細'**
  String get ui613;

  /// No description provided for @ui614.
  ///
  /// In zh, this message translates to:
  /// **'帳戶異動'**
  String get ui614;

  /// No description provided for @ui615.
  ///
  /// In zh, this message translates to:
  /// **'異動後餘額：{p0}'**
  String ui615(String p0);

  /// No description provided for @ui616.
  ///
  /// In zh, this message translates to:
  /// **'剩餘點數：{p0}'**
  String ui616(String p0);

  /// No description provided for @ui617.
  ///
  /// In zh, this message translates to:
  /// **'到期日：{p0}'**
  String ui617(String p0);

  /// No description provided for @ui618.
  ///
  /// In zh, this message translates to:
  /// **'點數與購物金折抵明細'**
  String get ui618;

  /// No description provided for @ui619.
  ///
  /// In zh, this message translates to:
  /// **'沒有點數或購物金折抵'**
  String get ui619;

  /// No description provided for @ui620.
  ///
  /// In zh, this message translates to:
  /// **'已歸還'**
  String get ui620;

  /// No description provided for @ui621.
  ///
  /// In zh, this message translates to:
  /// **'全部狀態'**
  String get ui621;

  /// No description provided for @ui622.
  ///
  /// In zh, this message translates to:
  /// **'待付款'**
  String get ui622;

  /// No description provided for @ui623.
  ///
  /// In zh, this message translates to:
  /// **'待出貨'**
  String get ui623;

  /// No description provided for @ui624.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get ui624;

  /// No description provided for @ui625.
  ///
  /// In zh, this message translates to:
  /// **'退貨處理中'**
  String get ui625;

  /// No description provided for @ui626.
  ///
  /// In zh, this message translates to:
  /// **'付款待核對'**
  String get ui626;

  /// No description provided for @ui627.
  ///
  /// In zh, this message translates to:
  /// **'最新優先'**
  String get ui627;

  /// No description provided for @ui628.
  ///
  /// In zh, this message translates to:
  /// **'最舊優先'**
  String get ui628;

  /// No description provided for @ui629.
  ///
  /// In zh, this message translates to:
  /// **'金額高到低'**
  String get ui629;

  /// No description provided for @ui630.
  ///
  /// In zh, this message translates to:
  /// **'金額低到高'**
  String get ui630;

  /// No description provided for @ui631.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get ui631;

  /// No description provided for @ui632.
  ///
  /// In zh, this message translates to:
  /// **'這個篩選條件沒有訂單'**
  String get ui632;

  /// No description provided for @ui633.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 等 {p1} 款 · 共 {p2} 件'**
  String ui633(String p0, String p1, String p2);

  /// No description provided for @ui634.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · 共 {p1} 件'**
  String ui634(String p0, String p1);

  /// No description provided for @ui635.
  ///
  /// In zh, this message translates to:
  /// **'訂金已付，待付尾款（{p0} 前）'**
  String ui635(String p0);

  /// No description provided for @ui636.
  ///
  /// In zh, this message translates to:
  /// **'訂金已付，待付尾款'**
  String get ui636;

  /// No description provided for @ui637.
  ///
  /// In zh, this message translates to:
  /// **'請在 {p0} 前完成付款'**
  String ui637(String p0);

  /// No description provided for @ui638.
  ///
  /// In zh, this message translates to:
  /// **'付款通知待人工核對'**
  String get ui638;

  /// No description provided for @ui639.
  ///
  /// In zh, this message translates to:
  /// **'訂單合計'**
  String get ui639;

  /// No description provided for @ui640.
  ///
  /// In zh, this message translates to:
  /// **'建立 {p0}'**
  String ui640(String p0);

  /// No description provided for @ui641.
  ///
  /// In zh, this message translates to:
  /// **'付款期限 {p0}'**
  String ui641(String p0);

  /// No description provided for @ui642.
  ///
  /// In zh, this message translates to:
  /// **'訂金付款'**
  String get ui642;

  /// No description provided for @ui643.
  ///
  /// In zh, this message translates to:
  /// **'付款'**
  String get ui643;

  /// No description provided for @ui644.
  ///
  /// In zh, this message translates to:
  /// **'訂金與尾款'**
  String get ui644;

  /// No description provided for @ui645.
  ///
  /// In zh, this message translates to:
  /// **'訂金'**
  String get ui645;

  /// No description provided for @ui646.
  ///
  /// In zh, this message translates to:
  /// **'尾款'**
  String get ui646;

  /// No description provided for @ui647.
  ///
  /// In zh, this message translates to:
  /// **'未付款，訂單已結束'**
  String get ui647;

  /// No description provided for @ui648.
  ///
  /// In zh, this message translates to:
  /// **'訂金付款後，到貨時通知支付尾款'**
  String get ui648;

  /// No description provided for @ui649.
  ///
  /// In zh, this message translates to:
  /// **'待付尾款'**
  String get ui649;

  /// No description provided for @ui650.
  ///
  /// In zh, this message translates to:
  /// **'尾款已付清'**
  String get ui650;

  /// No description provided for @ui651.
  ///
  /// In zh, this message translates to:
  /// **'尾款期限 {p0}'**
  String ui651(String p0);

  /// No description provided for @ui652.
  ///
  /// In zh, this message translates to:
  /// **'尾款付款 {p0}'**
  String ui652(String p0);

  /// No description provided for @ui653.
  ///
  /// In zh, this message translates to:
  /// **'商品快照'**
  String get ui653;

  /// No description provided for @ui654.
  ///
  /// In zh, this message translates to:
  /// **'延期'**
  String get ui654;

  /// No description provided for @ui655.
  ///
  /// In zh, this message translates to:
  /// **'調整'**
  String get ui655;

  /// No description provided for @ui656.
  ///
  /// In zh, this message translates to:
  /// **'收件資訊'**
  String get ui656;

  /// No description provided for @ui657.
  ///
  /// In zh, this message translates to:
  /// **'履約進度'**
  String get ui657;

  /// No description provided for @ui658.
  ///
  /// In zh, this message translates to:
  /// **'已分配 {p0} 件'**
  String ui658(String p0);

  /// No description provided for @ui659.
  ///
  /// In zh, this message translates to:
  /// **'模擬貨件 {p0}'**
  String ui659(String p0);

  /// No description provided for @ui660.
  ///
  /// In zh, this message translates to:
  /// **'出貨 {p0}'**
  String ui660(String p0);

  /// No description provided for @ui661.
  ///
  /// In zh, this message translates to:
  /// **'送達 {p0}'**
  String ui661(String p0);

  /// No description provided for @ui662.
  ///
  /// In zh, this message translates to:
  /// **'退款進度'**
  String get ui662;

  /// No description provided for @ui663.
  ///
  /// In zh, this message translates to:
  /// **'模擬全額退款 {p0}'**
  String ui663(String p0);

  /// No description provided for @ui664.
  ///
  /// In zh, this message translates to:
  /// **'退貨進度'**
  String get ui664;

  /// No description provided for @ui665.
  ///
  /// In zh, this message translates to:
  /// **'取消訂單'**
  String get ui665;

  /// No description provided for @ui666.
  ///
  /// In zh, this message translates to:
  /// **'取消這筆訂單？'**
  String get ui666;

  /// No description provided for @ui667.
  ///
  /// In zh, this message translates to:
  /// **'取消後會釋放保留的庫存或預購名額。'**
  String get ui667;

  /// No description provided for @ui668.
  ///
  /// In zh, this message translates to:
  /// **'確認取消'**
  String get ui668;

  /// No description provided for @ui669.
  ///
  /// In zh, this message translates to:
  /// **'模擬付款'**
  String get ui669;

  /// No description provided for @ui670.
  ///
  /// In zh, this message translates to:
  /// **'僅測試交易流程，不會收取款項。'**
  String get ui670;

  /// No description provided for @ui671.
  ///
  /// In zh, this message translates to:
  /// **'目前未開啟模擬付款'**
  String get ui671;

  /// No description provided for @ui672.
  ///
  /// In zh, this message translates to:
  /// **'建立尾款模擬付款（{p0}）'**
  String ui672(String p0);

  /// No description provided for @ui673.
  ///
  /// In zh, this message translates to:
  /// **'建立訂金模擬付款（{p0}）'**
  String ui673(String p0);

  /// No description provided for @ui674.
  ///
  /// In zh, this message translates to:
  /// **'建立模擬付款（{p0}）'**
  String ui674(String p0);

  /// No description provided for @ui675.
  ///
  /// In zh, this message translates to:
  /// **'建立模擬付款'**
  String get ui675;

  /// No description provided for @ui676.
  ///
  /// In zh, this message translates to:
  /// **'綠界測試信用卡 · '**
  String get ui676;

  /// No description provided for @ui677.
  ///
  /// In zh, this message translates to:
  /// **'訂金 · '**
  String get ui677;

  /// No description provided for @ui678.
  ///
  /// In zh, this message translates to:
  /// **'尾款 · '**
  String get ui678;

  /// No description provided for @ui679.
  ///
  /// In zh, this message translates to:
  /// **'此筆為網站發起的綠界測試付款，請在網站完成或等待結果。'**
  String get ui679;

  /// No description provided for @ui680.
  ///
  /// In zh, this message translates to:
  /// **'模擬成功'**
  String get ui680;

  /// No description provided for @ui681.
  ///
  /// In zh, this message translates to:
  /// **'模擬失敗'**
  String get ui681;

  /// No description provided for @ui682.
  ///
  /// In zh, this message translates to:
  /// **'準備中'**
  String get ui682;

  /// No description provided for @ui683.
  ///
  /// In zh, this message translates to:
  /// **'可出貨'**
  String get ui683;

  /// No description provided for @ui684.
  ///
  /// In zh, this message translates to:
  /// **'已出貨（測試物流）'**
  String get ui684;

  /// No description provided for @ui685.
  ///
  /// In zh, this message translates to:
  /// **'已送達（測試物流）'**
  String get ui685;

  /// No description provided for @ui686.
  ///
  /// In zh, this message translates to:
  /// **'運費待店長確認'**
  String get ui686;

  /// No description provided for @ui687.
  ///
  /// In zh, this message translates to:
  /// **'等待支付尾款'**
  String get ui687;

  /// No description provided for @ui688.
  ///
  /// In zh, this message translates to:
  /// **'等待預購到貨'**
  String get ui688;

  /// No description provided for @ui689.
  ///
  /// In zh, this message translates to:
  /// **'配送'**
  String get ui689;

  /// No description provided for @ui690.
  ///
  /// In zh, this message translates to:
  /// **'取貨門市：{p0} {p1}（測試門市）'**
  String ui690(String p0, String p1);

  /// No description provided for @ui691.
  ///
  /// In zh, this message translates to:
  /// **'寄送：{p0} {p1}{p2}{p3}'**
  String ui691(String p0, String p1, String p2, String p3);

  /// No description provided for @ui692.
  ///
  /// In zh, this message translates to:
  /// **'收件人：{p0} · {p1}'**
  String ui692(String p0, String p1);

  /// No description provided for @ui693.
  ///
  /// In zh, this message translates to:
  /// **'包裹運費'**
  String get ui693;

  /// No description provided for @ui694.
  ///
  /// In zh, this message translates to:
  /// **'與另外 {p0} 張訂單一起寄送，全部可出貨後才寄出'**
  String ui694(String p0);

  /// No description provided for @ui695.
  ///
  /// In zh, this message translates to:
  /// **'測試貨件號 {p0}（沒有實際寄送）'**
  String ui695(String p0);

  /// No description provided for @ui696.
  ///
  /// In zh, this message translates to:
  /// **'可使用'**
  String get ui696;

  /// No description provided for @ui697.
  ///
  /// In zh, this message translates to:
  /// **'訂單保留中'**
  String get ui697;

  /// No description provided for @ui698.
  ///
  /// In zh, this message translates to:
  /// **'已使用'**
  String get ui698;

  /// No description provided for @ui699.
  ///
  /// In zh, this message translates to:
  /// **'已撤銷'**
  String get ui699;

  /// No description provided for @ui700.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有優惠活動'**
  String get ui700;

  /// No description provided for @ui701.
  ///
  /// In zh, this message translates to:
  /// **'購物車結帳自動試算'**
  String get ui701;

  /// No description provided for @ui702.
  ///
  /// In zh, this message translates to:
  /// **'請至會員優惠券中心領取'**
  String get ui702;

  /// No description provided for @ui703.
  ///
  /// In zh, this message translates to:
  /// **'名額已滿'**
  String get ui703;

  /// No description provided for @ui704.
  ///
  /// In zh, this message translates to:
  /// **'領券中心'**
  String get ui704;

  /// No description provided for @ui705.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有優惠券'**
  String get ui705;

  /// No description provided for @ui706.
  ///
  /// In zh, this message translates to:
  /// **'目前無法使用'**
  String get ui706;

  /// No description provided for @ui707.
  ///
  /// In zh, this message translates to:
  /// **'請於購物車結帳時選用'**
  String get ui707;

  /// No description provided for @ui708.
  ///
  /// In zh, this message translates to:
  /// **'目前無法使用，請於結帳時核對資格'**
  String get ui708;

  /// No description provided for @ui709.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有可領取的活動'**
  String get ui709;

  /// No description provided for @ui710.
  ///
  /// In zh, this message translates to:
  /// **'已領取'**
  String get ui710;

  /// No description provided for @ui711.
  ///
  /// In zh, this message translates to:
  /// **'領取優惠券'**
  String get ui711;

  /// No description provided for @ui712.
  ///
  /// In zh, this message translates to:
  /// **'已領取優惠券，請至可使用分頁查看'**
  String get ui712;

  /// No description provided for @ui713.
  ///
  /// In zh, this message translates to:
  /// **'此訂單商品'**
  String get ui713;

  /// No description provided for @ui714.
  ///
  /// In zh, this message translates to:
  /// **'優惠分攤明細'**
  String get ui714;

  /// No description provided for @ui715.
  ///
  /// In zh, this message translates to:
  /// **'沒有優惠分攤明細'**
  String get ui715;

  /// No description provided for @ui716.
  ///
  /// In zh, this message translates to:
  /// **'商品：{p0}'**
  String ui716(String p0);

  /// No description provided for @ui717.
  ///
  /// In zh, this message translates to:
  /// **'已回沖'**
  String get ui717;

  /// No description provided for @ui718.
  ///
  /// In zh, this message translates to:
  /// **'審核中'**
  String get ui718;

  /// No description provided for @ui719.
  ///
  /// In zh, this message translates to:
  /// **'已公開'**
  String get ui719;

  /// No description provided for @ui720.
  ///
  /// In zh, this message translates to:
  /// **'未通過審核'**
  String get ui720;

  /// No description provided for @ui721.
  ///
  /// In zh, this message translates to:
  /// **'已隱藏'**
  String get ui721;

  /// No description provided for @ui722.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有評價'**
  String get ui722;

  /// No description provided for @ui723.
  ///
  /// In zh, this message translates to:
  /// **'需有已出貨且未全額退款的本人訂單才能評價；請從商品詳情撰寫評價。'**
  String get ui723;

  /// No description provided for @ui724.
  ///
  /// In zh, this message translates to:
  /// **'{p0} 星'**
  String ui724(String p0);

  /// No description provided for @ui725.
  ///
  /// In zh, this message translates to:
  /// **'編輯／刪除評價'**
  String get ui725;

  /// No description provided for @ui726.
  ///
  /// In zh, this message translates to:
  /// **'查看商品'**
  String get ui726;

  /// No description provided for @ui727.
  ///
  /// In zh, this message translates to:
  /// **'商品目前未公開'**
  String get ui727;

  /// No description provided for @ui728.
  ///
  /// In zh, this message translates to:
  /// **'此商品目前未公開，無法撰寫評價'**
  String get ui728;

  /// No description provided for @ui729.
  ///
  /// In zh, this message translates to:
  /// **'評價已刪除，不能復原或重新建立'**
  String get ui729;

  /// No description provided for @ui730.
  ///
  /// In zh, this message translates to:
  /// **'需有已出貨且未全額退款的本人訂單才能評價。送出或編輯後須重新審核。'**
  String get ui730;

  /// No description provided for @ui731.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（{p1} 星）'**
  String ui731(String p0, String p1);

  /// No description provided for @ui732.
  ///
  /// In zh, this message translates to:
  /// **'商品已下架或未公開，只能刪除這則評價。'**
  String get ui732;

  /// No description provided for @ui733.
  ///
  /// In zh, this message translates to:
  /// **'目前 App 提供文字評價，圖片上傳將於後續提供。'**
  String get ui733;

  /// No description provided for @ui734.
  ///
  /// In zh, this message translates to:
  /// **'已附 {p0} 張圖片，編輯文字會保留圖片。'**
  String ui734(String p0);

  /// No description provided for @ui735.
  ///
  /// In zh, this message translates to:
  /// **'評分'**
  String get ui735;

  /// No description provided for @ui736.
  ///
  /// In zh, this message translates to:
  /// **'評價標題（選填）'**
  String get ui736;

  /// No description provided for @ui737.
  ///
  /// In zh, this message translates to:
  /// **'標題最多 60 字'**
  String get ui737;

  /// No description provided for @ui738.
  ///
  /// In zh, this message translates to:
  /// **'評價內容'**
  String get ui738;

  /// No description provided for @ui739.
  ///
  /// In zh, this message translates to:
  /// **'評價內容須為 10–2000 字'**
  String get ui739;

  /// No description provided for @ui740.
  ///
  /// In zh, this message translates to:
  /// **'送出評價'**
  String get ui740;

  /// No description provided for @ui741.
  ///
  /// In zh, this message translates to:
  /// **'刪除評價'**
  String get ui741;

  /// No description provided for @ui742.
  ///
  /// In zh, this message translates to:
  /// **'刪除這則評價？'**
  String get ui742;

  /// No description provided for @ui743.
  ///
  /// In zh, this message translates to:
  /// **'刪除後不能復原或重新建立，文字及圖片將移除。'**
  String get ui743;

  /// No description provided for @ui744.
  ///
  /// In zh, this message translates to:
  /// **'確認刪除'**
  String get ui744;

  /// No description provided for @ui745.
  ///
  /// In zh, this message translates to:
  /// **'等待尾款'**
  String get ui745;

  /// No description provided for @ui746.
  ///
  /// In zh, this message translates to:
  /// **'付款待核對或退貨中'**
  String get ui746;

  /// No description provided for @ui747.
  ///
  /// In zh, this message translates to:
  /// **'承擔運費的訂單已取消，請聯絡客服'**
  String get ui747;

  /// No description provided for @ui748.
  ///
  /// In zh, this message translates to:
  /// **'等待中 · {p0}'**
  String ui748(String p0);

  /// No description provided for @ui749.
  ///
  /// In zh, this message translates to:
  /// **'原因待確認'**
  String get ui749;

  /// No description provided for @ui750.
  ///
  /// In zh, this message translates to:
  /// **'已合併'**
  String get ui750;

  /// No description provided for @ui751.
  ///
  /// In zh, this message translates to:
  /// **'運費差額'**
  String get ui751;

  /// No description provided for @ui752.
  ///
  /// In zh, this message translates to:
  /// **'{p0} · {p1}\n目前不會自動退款。'**
  String ui752(String p0, String p1);

  /// No description provided for @ui753.
  ///
  /// In zh, this message translates to:
  /// **'待店家審核'**
  String get ui753;

  /// No description provided for @ui754.
  ///
  /// In zh, this message translates to:
  /// **'已記錄模擬折抵'**
  String get ui754;

  /// No description provided for @ui755.
  ///
  /// In zh, this message translates to:
  /// **'已結案'**
  String get ui755;

  /// No description provided for @ui756.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get ui756;

  /// No description provided for @ui757.
  ///
  /// In zh, this message translates to:
  /// **'合併 {p0} 張出貨單'**
  String ui757(String p0);

  /// No description provided for @ui758.
  ///
  /// In zh, this message translates to:
  /// **'只合併寄送，不改訂單金額與付款；運費差額會由店家審核，目前不會自動退款\n\n配送方式與收件資料須相同；任一張暫存中，合併後沿用最早的暫存期限。'**
  String get ui758;

  /// No description provided for @ui759.
  ///
  /// In zh, this message translates to:
  /// **'確認合併'**
  String get ui759;

  /// No description provided for @ui760.
  ///
  /// In zh, this message translates to:
  /// **'出貨單 {p0}'**
  String ui760(String p0);

  /// No description provided for @ui761.
  ///
  /// In zh, this message translates to:
  /// **'物流追蹤'**
  String get ui761;

  /// No description provided for @ui762.
  ///
  /// In zh, this message translates to:
  /// **'配送方式：{p0}'**
  String ui762(String p0);

  /// No description provided for @ui763.
  ///
  /// In zh, this message translates to:
  /// **'商品金額'**
  String get ui763;

  /// No description provided for @ui764.
  ///
  /// In zh, this message translates to:
  /// **'暫存至 {p0}'**
  String ui764(String p0);

  /// No description provided for @ui765.
  ///
  /// In zh, this message translates to:
  /// **'內含訂單'**
  String get ui765;

  /// No description provided for @ui766.
  ///
  /// In zh, this message translates to:
  /// **'合併寄送'**
  String get ui766;

  /// No description provided for @ui767.
  ///
  /// In zh, this message translates to:
  /// **'暫存到倉庫'**
  String get ui767;

  /// No description provided for @ui768.
  ///
  /// In zh, this message translates to:
  /// **'取消暫存、安排寄送'**
  String get ui768;

  /// No description provided for @ui769.
  ///
  /// In zh, this message translates to:
  /// **'暫存期間不會出貨，期限 {p0} 天（測試設定，正式政策待核定）。'**
  String ui769(String p0);

  /// No description provided for @ui770.
  ///
  /// In zh, this message translates to:
  /// **'已選 {p0} 張（合併需 2–10 張）'**
  String ui770(String p0);

  /// No description provided for @ui771.
  ///
  /// In zh, this message translates to:
  /// **'合併選取的出貨單'**
  String get ui771;

  /// No description provided for @ui772.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有出貨單'**
  String get ui772;

  /// No description provided for @ui773.
  ///
  /// In zh, this message translates to:
  /// **'退換貨／瑕疵'**
  String get ui773;

  /// No description provided for @ui774.
  ///
  /// In zh, this message translates to:
  /// **'帳號'**
  String get ui774;

  /// No description provided for @ui775.
  ///
  /// In zh, this message translates to:
  /// **'商品'**
  String get ui775;

  /// No description provided for @ui776.
  ///
  /// In zh, this message translates to:
  /// **'等待客服回覆'**
  String get ui776;

  /// No description provided for @ui777.
  ///
  /// In zh, this message translates to:
  /// **'客服已回覆'**
  String get ui777;

  /// No description provided for @ui778.
  ///
  /// In zh, this message translates to:
  /// **'已解決'**
  String get ui778;

  /// No description provided for @ui779.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有客服單'**
  String get ui779;

  /// No description provided for @ui780.
  ///
  /// In zh, this message translates to:
  /// **'建立客服單'**
  String get ui780;

  /// No description provided for @ui781.
  ///
  /// In zh, this message translates to:
  /// **'無法取得回答，請稍後重試'**
  String get ui781;

  /// No description provided for @ui782.
  ///
  /// In zh, this message translates to:
  /// **'僅依已發布的政策回答，不查詢訂單。此頁不保存問答紀錄。'**
  String get ui782;

  /// No description provided for @ui783.
  ///
  /// In zh, this message translates to:
  /// **'政策問題'**
  String get ui783;

  /// No description provided for @ui784.
  ///
  /// In zh, this message translates to:
  /// **'請輸入 2–500 字的問題'**
  String get ui784;

  /// No description provided for @ui785.
  ///
  /// In zh, this message translates to:
  /// **'詢問政策助理'**
  String get ui785;

  /// No description provided for @ui786.
  ///
  /// In zh, this message translates to:
  /// **'回答'**
  String get ui786;

  /// No description provided for @ui787.
  ///
  /// In zh, this message translates to:
  /// **'政策'**
  String get ui787;

  /// No description provided for @ui788.
  ///
  /// In zh, this message translates to:
  /// **'找不到相關政策內容'**
  String get ui788;

  /// No description provided for @ui789.
  ///
  /// In zh, this message translates to:
  /// **'請前往客服中心取得協助；訪客需先登入才能建立客服單。'**
  String get ui789;

  /// No description provided for @ui790.
  ///
  /// In zh, this message translates to:
  /// **'前往客服中心'**
  String get ui790;

  /// No description provided for @ui791.
  ///
  /// In zh, this message translates to:
  /// **'AI 依政策頁整理，內容以政策頁原文為準'**
  String get ui791;

  /// No description provided for @ui792.
  ///
  /// In zh, this message translates to:
  /// **'類別'**
  String get ui792;

  /// No description provided for @ui793.
  ///
  /// In zh, this message translates to:
  /// **'主旨'**
  String get ui793;

  /// No description provided for @ui794.
  ///
  /// In zh, this message translates to:
  /// **'請填寫主旨'**
  String get ui794;

  /// No description provided for @ui795.
  ///
  /// In zh, this message translates to:
  /// **'內容'**
  String get ui795;

  /// No description provided for @ui796.
  ///
  /// In zh, this message translates to:
  /// **'未關聯訂單（選填）'**
  String get ui796;

  /// No description provided for @ui797.
  ///
  /// In zh, this message translates to:
  /// **'關聯{p0}訂單：{p1}'**
  String ui797(String p0, String p1);

  /// No description provided for @ui798.
  ///
  /// In zh, this message translates to:
  /// **'選擇關聯訂單'**
  String get ui798;

  /// No description provided for @ui799.
  ///
  /// In zh, this message translates to:
  /// **'移除關聯'**
  String get ui799;

  /// No description provided for @ui800.
  ///
  /// In zh, this message translates to:
  /// **'送出客服單'**
  String get ui800;

  /// No description provided for @ui801.
  ///
  /// In zh, this message translates to:
  /// **'選擇本人訂單'**
  String get ui801;

  /// No description provided for @ui802.
  ///
  /// In zh, this message translates to:
  /// **'找不到訂單時可返回，不關聯訂單也能送出。'**
  String get ui802;

  /// No description provided for @ui803.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有可選訂單，可不關聯訂單'**
  String get ui803;

  /// No description provided for @ui804.
  ///
  /// In zh, this message translates to:
  /// **'關聯現貨訂單：{p0}'**
  String ui804(String p0);

  /// No description provided for @ui805.
  ///
  /// In zh, this message translates to:
  /// **'關聯預購訂單：{p0}'**
  String ui805(String p0);

  /// No description provided for @ui806.
  ///
  /// In zh, this message translates to:
  /// **'客服 · {p0}'**
  String ui806(String p0);

  /// No description provided for @ui807.
  ///
  /// In zh, this message translates to:
  /// **'顧客'**
  String get ui807;

  /// No description provided for @ui808.
  ///
  /// In zh, this message translates to:
  /// **'客服單已結案，請建立新的客服單。'**
  String get ui808;

  /// No description provided for @ui809.
  ///
  /// In zh, this message translates to:
  /// **'建立新單'**
  String get ui809;

  /// No description provided for @ui810.
  ///
  /// In zh, this message translates to:
  /// **'回覆內容'**
  String get ui810;

  /// No description provided for @ui811.
  ///
  /// In zh, this message translates to:
  /// **'送出回覆'**
  String get ui811;

  /// No description provided for @ui812.
  ///
  /// In zh, this message translates to:
  /// **'已收件'**
  String get ui812;

  /// No description provided for @ui813.
  ///
  /// In zh, this message translates to:
  /// **'運送中'**
  String get ui813;

  /// No description provided for @ui814.
  ///
  /// In zh, this message translates to:
  /// **'已到門市'**
  String get ui814;

  /// No description provided for @ui815.
  ///
  /// In zh, this message translates to:
  /// **'配送中'**
  String get ui815;

  /// No description provided for @ui816.
  ///
  /// In zh, this message translates to:
  /// **'配送異常'**
  String get ui816;

  /// No description provided for @ui817.
  ///
  /// In zh, this message translates to:
  /// **'已退回'**
  String get ui817;

  /// No description provided for @ui818.
  ///
  /// In zh, this message translates to:
  /// **'測試物流，非真實物流資訊'**
  String get ui818;

  /// No description provided for @ui819.
  ///
  /// In zh, this message translates to:
  /// **'出貨單：{p0}'**
  String ui819(String p0);

  /// No description provided for @ui820.
  ///
  /// In zh, this message translates to:
  /// **'物流商：{p0}'**
  String ui820(String p0);

  /// No description provided for @ui821.
  ///
  /// In zh, this message translates to:
  /// **'尚未提供'**
  String get ui821;

  /// No description provided for @ui822.
  ///
  /// In zh, this message translates to:
  /// **'貨件號：{p0}'**
  String ui822(String p0);

  /// No description provided for @ui823.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有物流事件'**
  String get ui823;

  /// No description provided for @ui824.
  ///
  /// In zh, this message translates to:
  /// **'條款審核中'**
  String get ui824;

  /// No description provided for @ui825.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有政策與說明'**
  String get ui825;

  /// No description provided for @ui826.
  ///
  /// In zh, this message translates to:
  /// **'顧客 App 請使用 Android 或 iOS。瀏覽器測試使用獨立測試入口。'**
  String get ui826;

  /// No description provided for @ui827.
  ///
  /// In zh, this message translates to:
  /// **'App 設定無法載入'**
  String get ui827;

  /// No description provided for @ui828.
  ///
  /// In zh, this message translates to:
  /// **'運費 {p0}，滿 {p1} 免運'**
  String ui828(String p0, String p1);

  /// No description provided for @ui829.
  ///
  /// In zh, this message translates to:
  /// **'運費 {p0}'**
  String ui829(String p0);

  /// No description provided for @ui830.
  ///
  /// In zh, this message translates to:
  /// **'訂金付款 {p0}'**
  String ui830(String p0);

  /// No description provided for @ui831.
  ///
  /// In zh, this message translates to:
  /// **'付款 {p0}'**
  String ui831(String p0);

  /// No description provided for @ui832.
  ///
  /// In zh, this message translates to:
  /// **'延期：{p0} ～ {p1} → {p2} ～ {p3}。{p4}'**
  String ui832(String p0, String p1, String p2, String p3, String p4);

  /// No description provided for @ui833.
  ///
  /// In zh, this message translates to:
  /// **'調整：{p0} ～ {p1} → {p2} ～ {p3}。{p4}'**
  String ui833(String p0, String p1, String p2, String p3, String p4);

  /// No description provided for @ui834.
  ///
  /// In zh, this message translates to:
  /// **'剩餘備用碼：{p0}'**
  String ui834(String p0);

  /// No description provided for @ui835.
  ///
  /// In zh, this message translates to:
  /// **'{p0}（目前裝置）'**
  String ui835(String p0);

  /// No description provided for @ui836.
  ///
  /// In zh, this message translates to:
  /// **'目前狀態：{p0}'**
  String ui836(String p0);

  /// No description provided for @ui837.
  ///
  /// In zh, this message translates to:
  /// **'冷靜期至 {p0}'**
  String ui837(String p0);

  /// No description provided for @ui838.
  ///
  /// In zh, this message translates to:
  /// **'需先完成：{p0}'**
  String ui838(String p0);

  /// No description provided for @ui839.
  ///
  /// In zh, this message translates to:
  /// **'{p0}／{p1}：{p2}'**
  String ui839(String p0, String p1, String p2);

  /// No description provided for @ui840.
  ///
  /// In zh, this message translates to:
  /// **'預購訂單：{p0}'**
  String ui840(String p0);

  /// No description provided for @ui841.
  ///
  /// In zh, this message translates to:
  /// **'現貨訂單：{p0}'**
  String ui841(String p0);

  /// No description provided for @ui842.
  ///
  /// In zh, this message translates to:
  /// **'正在等待外部瀏覽器授權。完成後請返回 App。'**
  String get ui842;

  /// No description provided for @ui843.
  ///
  /// In zh, this message translates to:
  /// **'授權已逾時，請重試。'**
  String get ui843;

  /// No description provided for @ui844.
  ///
  /// In zh, this message translates to:
  /// **'無法開啟授權頁面，請重試。'**
  String get ui844;

  /// No description provided for @ui845.
  ///
  /// In zh, this message translates to:
  /// **'此 Google／LINE 帳號尚未綁定，請先用帳號密碼登入，再到帳號設定綁定'**
  String get ui845;

  /// No description provided for @ui846.
  ///
  /// In zh, this message translates to:
  /// **'第三方帳號已綁定。'**
  String get ui846;

  /// No description provided for @ui847.
  ///
  /// In zh, this message translates to:
  /// **'已取消授權，可以重試。'**
  String get ui847;

  /// No description provided for @ui848.
  ///
  /// In zh, this message translates to:
  /// **'第三方授權失敗，請重試。'**
  String get ui848;

  /// No description provided for @ui849.
  ///
  /// In zh, this message translates to:
  /// **'此裝置未設定 Android 推播，或目前平台不支援。'**
  String get ui849;

  /// No description provided for @ui850.
  ///
  /// In zh, this message translates to:
  /// **'伺服器尚未開放推播，請稍後重試。'**
  String get ui850;

  /// No description provided for @ui851.
  ///
  /// In zh, this message translates to:
  /// **'推播註冊失敗，請核對未完成操作後重試。'**
  String get ui851;

  /// No description provided for @ui852.
  ///
  /// In zh, this message translates to:
  /// **'此裝置可啟用推播；實際送達依伺服器與通知權限設定。'**
  String get ui852;

  /// No description provided for @ui853.
  ///
  /// In zh, this message translates to:
  /// **'通知權限未開啟，請到系統設定允許通知後重試。'**
  String get ui853;

  /// No description provided for @ui854.
  ///
  /// In zh, this message translates to:
  /// **'已在此裝置啟用推播。'**
  String get ui854;

  /// No description provided for @ui855.
  ///
  /// In zh, this message translates to:
  /// **'綁定 {p0}'**
  String ui855(String p0);

  /// No description provided for @ui856.
  ///
  /// In zh, this message translates to:
  /// **'使用 {p0} 登入'**
  String ui856(String p0);

  /// No description provided for @ui857.
  ///
  /// In zh, this message translates to:
  /// **'取消授權'**
  String get ui857;

  /// No description provided for @ui858.
  ///
  /// In zh, this message translates to:
  /// **'綁定前請驗證目前密碼'**
  String get ui858;

  /// No description provided for @ui859.
  ///
  /// In zh, this message translates to:
  /// **'繼續授權'**
  String get ui859;

  /// No description provided for @ui860.
  ///
  /// In zh, this message translates to:
  /// **'在此裝置啟用推播'**
  String get ui860;

  /// No description provided for @ui863.
  ///
  /// In zh, this message translates to:
  /// **'請更新 App 後再使用'**
  String get ui863;

  /// No description provided for @ui864.
  ///
  /// In zh, this message translates to:
  /// **'這個版本已不再支援。請安裝最新版本，你的帳號與訂單不受影響。'**
  String get ui864;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
