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
