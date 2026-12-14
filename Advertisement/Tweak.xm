#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

#pragma mark - Configuration

static NSString * const ADInviteCodeCracked = @"dwKnP54TxC";
static NSString * const ADInviteCodePublished = @"Kr2pvPfEUR";

static NSString * const ADInviteBaseURL = @"https://discord.gg/";
static NSString * const ADInviteAPIBaseURL = @"https://discord.com/api/v10/invites/";
static NSString * const ADUserAgent = @"User/SXS";

static UIWindow *ADOverlayWindow = nil;
static UIWindow *ADPreviousKeyWindow = nil;
static BOOL ADDidPresent = NO;


#pragma mark - Localization

static NSString *ADLanguageCode(void) {
    NSString *preferred = NSLocale.preferredLanguages.firstObject ?: @"en";
    NSString *code = [[preferred componentsSeparatedByCharactersInSet:
        [NSCharacterSet characterSetWithCharactersInString:@"-_"]] firstObject];
    return code.lowercaseString ?: @"en";
}

static NSString *ADLocalized(NSString *key) {
    static NSDictionary<NSString *, NSDictionary<NSString *, NSString *> *> *translations;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        translations = @{
            @"close": @{
                @"en": @"Close", @"fr": @"Fermer", @"ar": @"إغلاق",
                @"es": @"Cerrar", @"de": @"Schließen", @"pt": @"Fechar",
                @"tr": @"Kapat", @"ru": @"Закрыть", @"zh": @"关闭",
                @"ja": @"閉じる", @"ko": @"닫기"
            },
            @"members": @{
                @"en": @"Members: %@", @"fr": @"Membres : %@", @"ar": @"الأعضاء: %@",
                @"es": @"Miembros: %@", @"de": @"Mitglieder: %@", @"pt": @"Membros: %@",
                @"tr": @"Üyeler: %@", @"ru": @"Участники: %@", @"zh": @"成员：%@",
                @"ja": @"メンバー: %@", @"ko": @"멤버: %@"
            },
            @"online": @{
                @"en": @"Online: %@", @"fr": @"En ligne : %@", @"ar": @"المتصلون: %@",
                @"es": @"En línea: %@", @"de": @"Online: %@", @"pt": @"Online: %@",
                @"tr": @"Çevrimiçi: %@", @"ru": @"В сети: %@", @"zh": @"在线：%@",
                @"ja": @"オンライン: %@", @"ko": @"온라인: %@"
            },
            @"tap_hint": @{
                @"en": @"Tap to copy / join server", @"fr": @"Toucher pour copier / rejoindre",
                @"ar": @"اضغط للنسخ / الانضمام", @"es": @"Toca para copiar / unirte",
                @"de": @"Tippen zum Kopieren / Beitreten", @"pt": @"Toque para copiar / entrar",
                @"tr": @"Kopyalamak / katılmak için dokun", @"ru": @"Нажмите, чтобы скопировать / войти",
                @"zh": @"轻点以复制 / 加入服务器", @"ja": @"タップしてコピー / サーバーに参加",
                @"ko": @"탭하여 복사 / 서버 참가"
            },
            @"cracked_by": @{
                @"en": @"CRACKED BY @60ve", @"fr": @"CRACKÉ PAR @60ve",
                @"ar": @"تم الكراك بواسطة @60ve", @"es": @"CRACKEADO POR @60ve",
                @"de": @"GEKNACKT VON @60ve", @"pt": @"CRACKEADO POR @60ve",
                @"tr": @"KIRAN: @60ve", @"ru": @"ВЗЛОМАНО @60ve",
                @"zh": @"破解者：@60ve", @"ja": @"クラック担当: @60ve", @"ko": @"크랙: @60ve"
            },
            @"published_by": @{
                @"en": @"PUBLISHED AND ADVERTISED BY @simplex00",
                @"fr": @"PUBLIÉ ET PROMU PAR @simplex00",
                @"ar": @"نُشر وتم الترويج له بواسطة @simplex00",
                @"es": @"PUBLICADO Y PROMOCIONADO POR @simplex00",
                @"de": @"VERÖFFENTLICHT UND BEWORBEN VON @simplex00",
                @"pt": @"PUBLICADO E DIVULGADO POR @simplex00",
                @"tr": @"YAYINLAYAN VE TANITAN: @simplex00",
                @"ru": @"ОПУБЛИКОВАНО И ПРОДВИГАЕТСЯ @simplex00",
                @"zh": @"发布及推广：@simplex00",
                @"ja": @"公開・宣伝: @simplex00",
                @"ko": @"게시 및 홍보: @simplex00"
            }
        };
    });

    NSString *language = ADLanguageCode();
    NSDictionary *localized = translations[key];
    return localized[language] ?: localized[@"en"] ?: key;
}

#pragma mark - Formatting

static NSString *ADFormattedCount(id value) {
    if (![value isKindOfClass:[NSNumber class]]) {
        return @"N/A";
    }

    NSNumberFormatter *formatter = [[NSNumberFormatter alloc] init];
    formatter.numberStyle = NSNumberFormatterDecimalStyle;
    formatter.maximumFractionDigits = 0;
    return [formatter stringFromNumber:value] ?: [value stringValue];
}

static NSURLRequest *ADRequest(NSURL *url) {
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:15.0];
    request.HTTPMethod = @"GET";
    [request setValue:ADUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    return request;
}


#pragma mark - Persistent server cache

static NSURL *ADCacheDirectoryURL(void) {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(
        NSApplicationSupportDirectory, NSUserDomainMask, YES);
    NSString *basePath = paths.firstObject;
    if (basePath.length == 0) return nil;

    NSString *directoryPath = [basePath stringByAppendingPathComponent:@"Advertisement"];
    NSError *directoryError = nil;
    [[NSFileManager defaultManager] createDirectoryAtPath:directoryPath
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:&directoryError];
    if (directoryError) return nil;
    return [NSURL fileURLWithPath:directoryPath isDirectory:YES];
}

static NSURL *ADCacheFileURL(NSString *inviteCode, NSString *kind) {
    NSURL *directoryURL = ADCacheDirectoryURL();
    if (!directoryURL || inviteCode.length == 0 || kind.length == 0) return nil;

    NSString *filename = [NSString stringWithFormat:@"%@-%@.%@",
                          kind, inviteCode, [kind isEqualToString:@"icon"] ? @"png" : @"json"];
    return [directoryURL URLByAppendingPathComponent:filename];
}

static void ADSaveInviteCache(NSString *inviteCode, NSDictionary *payload, NSDictionary *guild) {
    NSURL *cacheURL = ADCacheFileURL(inviteCode, @"invite");
    if (!cacheURL || ![payload isKindOfClass:[NSDictionary class]] ||
        ![guild isKindOfClass:[NSDictionary class]]) return;

    NSMutableDictionary *snapshot = [NSMutableDictionary dictionary];

    id name = guild[@"name"];
    id members = payload[@"approximate_member_count"];
    id online = payload[@"approximate_presence_count"];
    id guildID = guild[@"id"];
    id iconHash = guild[@"icon"];

    if ([name isKindOfClass:[NSString class]]) snapshot[@"name"] = name;
    if ([members isKindOfClass:[NSNumber class]]) snapshot[@"members"] = members;
    if ([online isKindOfClass:[NSNumber class]]) snapshot[@"online"] = online;
    if ([guildID isKindOfClass:[NSString class]]) snapshot[@"guild_id"] = guildID;
    if ([iconHash isKindOfClass:[NSString class]]) snapshot[@"icon_hash"] = iconHash;

    NSError *serializationError = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:&serializationError];
    if (!data || serializationError) return;
    [data writeToURL:cacheURL options:NSDataWritingAtomic error:nil];
}

#pragma mark - Server card

@interface ADServerCard : UIView
@property(nonatomic, strong) UILabel *attributionLabel;
@property(nonatomic, strong) UIImageView *iconView;
@property(nonatomic, strong) UILabel *nameLabel;
@property(nonatomic, strong) UILabel *countsLabel;
@property(nonatomic, strong) UILabel *hintLabel;
@property(nonatomic, copy) void (^tapHandler)(void);
- (instancetype)initWithAttribution:(NSString *)attribution fallbackName:(NSString *)fallbackName;
- (void)loadInviteCode:(NSString *)code;
- (void)loadCachedInviteCode:(NSString *)code;
- (void)setServerName:(NSString *)name memberCount:(id)members onlineCount:(id)online;
- (void)loadIconForGuildID:(NSString *)guildID hash:(NSString *)iconHash inviteCode:(NSString *)inviteCode;
@end

@implementation ADServerCard

- (instancetype)initWithAttribution:(NSString *)attribution fallbackName:(NSString *)fallbackName {
    self = [super initWithFrame:CGRectZero];
    if (!self) return nil;

    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    self.layer.cornerRadius = 17.0;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    self.clipsToBounds = YES;

    _attributionLabel = [[UILabel alloc] init];
    _attributionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _attributionLabel.text = attribution;
    _attributionLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.58];
    _attributionLabel.font = [UIFont systemFontOfSize:9.0 weight:UIFontWeightBold];
    _attributionLabel.textAlignment = NSTextAlignmentCenter;
    _attributionLabel.numberOfLines = 2;
    _attributionLabel.adjustsFontSizeToFitWidth = YES;
    _attributionLabel.minimumScaleFactor = 0.75;

    _iconView = [[UIImageView alloc] init];
    _iconView.translatesAutoresizingMaskIntoConstraints = NO;
    _iconView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    _iconView.contentMode = UIViewContentModeScaleAspectFill;
    _iconView.clipsToBounds = YES;
    _iconView.layer.cornerRadius = 29.0;
    _iconView.layer.borderWidth = 1.0;
    _iconView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;

    UILabel *fallback = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 58, 58)];
    fallback.text = @"D";
    fallback.textAlignment = NSTextAlignmentCenter;
    fallback.textColor = UIColor.whiteColor;
    fallback.font = [UIFont systemFontOfSize:29.0 weight:UIFontWeightHeavy];
    _iconView.image = nil;
    [_iconView addSubview:fallback];
    fallback.translatesAutoresizingMaskIntoConstraints = NO;
    [NSLayoutConstraint activateConstraints:@[
        [fallback.centerXAnchor constraintEqualToAnchor:_iconView.centerXAnchor],
        [fallback.centerYAnchor constraintEqualToAnchor:_iconView.centerYAnchor]
    ]];

    _nameLabel = [[UILabel alloc] init];
    _nameLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _nameLabel.text = fallbackName;
    _nameLabel.textColor = UIColor.whiteColor;
    _nameLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
    _nameLabel.textAlignment = NSTextAlignmentCenter;
    _nameLabel.numberOfLines = 2;
    _nameLabel.adjustsFontSizeToFitWidth = YES;
    _nameLabel.minimumScaleFactor = 0.78;

    _countsLabel = [[UILabel alloc] init];
    _countsLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _countsLabel.text = [NSString stringWithFormat:@"%@\n%@", [NSString stringWithFormat:ADLocalized(@"members"), @"—"], [NSString stringWithFormat:ADLocalized(@"online"), @"—"]];
    _countsLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.72];
    _countsLabel.font = [UIFont monospacedDigitSystemFontOfSize:10.5 weight:UIFontWeightMedium];
    _countsLabel.textAlignment = NSTextAlignmentCenter;
    _countsLabel.numberOfLines = 2;
    _countsLabel.adjustsFontSizeToFitWidth = YES;
    _countsLabel.minimumScaleFactor = 0.78;

    _hintLabel = [[UILabel alloc] init];
    _hintLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _hintLabel.text = ADLocalized(@"tap_hint");
    _hintLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.38];
    _hintLabel.font = [UIFont systemFontOfSize:7.5 weight:UIFontWeightMedium];
    _hintLabel.textAlignment = NSTextAlignmentCenter;
    _hintLabel.numberOfLines = 1;
    _hintLabel.adjustsFontSizeToFitWidth = YES;
    _hintLabel.minimumScaleFactor = 0.65;

    [self addSubview:_attributionLabel];
    [self addSubview:_iconView];
    [self addSubview:_nameLabel];
    [self addSubview:_countsLabel];
    [self addSubview:_hintLabel];

    UIButton *tapButton = [UIButton buttonWithType:UIButtonTypeCustom];
    tapButton.translatesAutoresizingMaskIntoConstraints = NO;
    tapButton.backgroundColor = UIColor.clearColor;
    [tapButton addTarget:self action:@selector(didTap) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:tapButton];

    [NSLayoutConstraint activateConstraints:@[
        [_attributionLabel.topAnchor constraintEqualToAnchor:self.topAnchor constant:11.0],
        [_attributionLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:7.0],
        [_attributionLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-7.0],
        [_attributionLabel.heightAnchor constraintGreaterThanOrEqualToConstant:25.0],

        [_iconView.topAnchor constraintEqualToAnchor:_attributionLabel.bottomAnchor constant:8.0],
        [_iconView.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [_iconView.widthAnchor constraintEqualToConstant:58.0],
        [_iconView.heightAnchor constraintEqualToConstant:58.0],

        [_nameLabel.topAnchor constraintEqualToAnchor:_iconView.bottomAnchor constant:7.0],
        [_nameLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:7.0],
        [_nameLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-7.0],
        [_nameLabel.heightAnchor constraintGreaterThanOrEqualToConstant:18.0],

        [_countsLabel.topAnchor constraintEqualToAnchor:_nameLabel.bottomAnchor constant:5.0],
        [_countsLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:5.0],
        [_countsLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-5.0],
        [_countsLabel.bottomAnchor constraintLessThanOrEqualToAnchor:_hintLabel.topAnchor constant:-4.0],
        [_hintLabel.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:5.0],
        [_hintLabel.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-5.0],
        [_hintLabel.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-9.0],

        [tapButton.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [tapButton.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [tapButton.topAnchor constraintEqualToAnchor:self.topAnchor],
        [tapButton.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
    ]];

    return self;
}

- (void)didTap {
    if (self.tapHandler) self.tapHandler();
}

- (void)setServerName:(NSString *)name memberCount:(id)members onlineCount:(id)online {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([name isKindOfClass:[NSString class]] && name.length > 0) {
            self.nameLabel.text = name;
        }
        self.countsLabel.text = [NSString stringWithFormat:@"%@\n%@",
            [NSString stringWithFormat:ADLocalized(@"members"), ADFormattedCount(members)],
            [NSString stringWithFormat:ADLocalized(@"online"), ADFormattedCount(online)]];
    });
}


- (void)loadCachedInviteCode:(NSString *)code {
    NSURL *cacheURL = ADCacheFileURL(code, @"invite");
    NSData *data = cacheURL ? [NSData dataWithContentsOfURL:cacheURL] : nil;
    if (data.length > 0) {
        NSError *jsonError = nil;
        id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (!jsonError && [object isKindOfClass:[NSDictionary class]]) {
            NSDictionary *snapshot = (NSDictionary *)object;
            [self setServerName:snapshot[@"name"]
                    memberCount:snapshot[@"members"]
                     onlineCount:snapshot[@"online"]];
        }
    }

    NSURL *iconURL = ADCacheFileURL(code, @"icon");
    UIImage *cachedIcon = iconURL ? [UIImage imageWithContentsOfFile:iconURL.path] : nil;
    if (cachedIcon) {
        self.iconView.image = cachedIcon;
        self.iconView.subviews.firstObject.hidden = YES;
    }
}

- (void)loadIconForGuildID:(NSString *)guildID hash:(NSString *)iconHash inviteCode:(NSString *)inviteCode {
    if (![guildID isKindOfClass:[NSString class]] || guildID.length == 0 ||
        ![iconHash isKindOfClass:[NSString class]] || iconHash.length == 0) {
        return;
    }

    NSString *extension = [iconHash hasPrefix:@"a_"] ? @"gif" : @"png";
    NSString *iconURLString = [NSString stringWithFormat:
        @"https://cdn.discordapp.com/icons/%@/%@.%@?size=128",
        guildID, iconHash, extension];
    NSURL *url = [NSURL URLWithString:iconURLString];
    if (!url) return;

    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:ADRequest(url)
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            (void)response;
            if (error || data.length == 0) return;
            UIImage *image = [UIImage imageWithData:data];
            if (!image) return;
            NSData *pngData = UIImagePNGRepresentation(image);
            NSURL *cachedIconURL = ADCacheFileURL(inviteCode, @"icon");
            if (pngData && cachedIconURL) {
                [pngData writeToURL:cachedIconURL options:NSDataWritingAtomic error:nil];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                weakSelf.iconView.image = image;
                weakSelf.iconView.subviews.firstObject.hidden = YES;
            });
        }];
    [task resume];
}

- (void)loadInviteCode:(NSString *)code {
    [self loadCachedInviteCode:code];

    NSString *urlString = [NSString stringWithFormat:@"%@%@?with_counts=true",
                           ADInviteAPIBaseURL, code];
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        [self setServerName:nil memberCount:nil onlineCount:nil];
        return;
    }

    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:ADRequest(url)
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            (void)response;
            if (error || data.length == 0) {
                return;
            }

            NSError *jsonError = nil;
            id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
            if (jsonError || ![object isKindOfClass:[NSDictionary class]]) {
                return;
            }

            NSDictionary *payload = (NSDictionary *)object;
            NSDictionary *guild = [payload[@"guild"] isKindOfClass:[NSDictionary class]]
                ? payload[@"guild"] : nil;

            if (!guild) {
                return;
            }

            NSString *name = [guild[@"name"] isKindOfClass:[NSString class]] ? guild[@"name"] : nil;
            NSString *guildID = [guild[@"id"] isKindOfClass:[NSString class]] ? guild[@"id"] : nil;
            NSString *iconHash = [guild[@"icon"] isKindOfClass:[NSString class]] ? guild[@"icon"] : nil;

            [weakSelf setServerName:name
                        memberCount:payload[@"approximate_member_count"]
                         onlineCount:payload[@"approximate_presence_count"]];

            ADSaveInviteCache(code, payload, guild);
            [weakSelf loadIconForGuildID:guildID hash:iconHash inviteCode:code];
        }];
    [task resume];
}

@end

#pragma mark - Overlay

@interface ADOverlayController : UIViewController
@property(nonatomic, strong) UIView *panel;
@end

@implementation ADOverlayController

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleLightContent;
}

- (BOOL)prefersStatusBarHidden {
    return NO;
}

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskAll;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.72];

    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleDark];
    UIVisualEffectView *panel = [[UIVisualEffectView alloc] initWithEffect:blur];
    panel.translatesAutoresizingMaskIntoConstraints = NO;
    panel.layer.cornerRadius = 23.0;
    panel.layer.borderWidth = 1.0;
    panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
    panel.clipsToBounds = YES;
    panel.layer.shadowColor = UIColor.blackColor.CGColor;
    panel.layer.shadowOpacity = 0.35;
    panel.layer.shadowRadius = 24.0;
    panel.layer.shadowOffset = CGSizeMake(0, 12);
    [self.view addSubview:panel];
    self.panel = panel;

    ADServerCard *cracked = [[ADServerCard alloc]
        initWithAttribution:ADLocalized(@"cracked_by")
        fallbackName:@"Discord Server"];
    ADServerCard *published = [[ADServerCard alloc]
        initWithAttribution:ADLocalized(@"published_by")
        fallbackName:@"SimpleXServer"];

    __weak typeof(self) weakSelf = self;
    cracked.tapHandler = ^{
        [weakSelf openInviteCode:ADInviteCodeCracked];
    };
    published.tapHandler = ^{
        [weakSelf openInviteCode:ADInviteCodePublished];
    };

    UIStackView *servers = [[UIStackView alloc] initWithArrangedSubviews:@[cracked, published]];
    servers.translatesAutoresizingMaskIntoConstraints = NO;
    servers.axis = UILayoutConstraintAxisHorizontal;
    servers.alignment = UIStackViewAlignmentFill;
    servers.distribution = UIStackViewDistributionFillEqually;
    servers.spacing = 10.0;
    [panel.contentView addSubview:servers];

    UIButton *closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    closeButton.translatesAutoresizingMaskIntoConstraints = NO;
    closeButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.12];
    closeButton.layer.cornerRadius = 18.0;
    closeButton.layer.borderWidth = 1.0;
    closeButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    [closeButton setTitle:ADLocalized(@"close") forState:UIControlStateNormal];
    [closeButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    closeButton.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
    [closeButton addTarget:self action:@selector(closePanel) forControlEvents:UIControlEventTouchUpInside];
    [panel.contentView addSubview:closeButton];

    [NSLayoutConstraint activateConstraints:@[
        [panel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [panel.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [panel.widthAnchor constraintLessThanOrEqualToConstant:500.0],
        [panel.widthAnchor constraintEqualToAnchor:self.view.widthAnchor constant:-28.0],
        [panel.heightAnchor constraintEqualToConstant:304.0],

        [servers.topAnchor constraintEqualToAnchor:panel.contentView.topAnchor constant:14.0],
        [servers.leadingAnchor constraintEqualToAnchor:panel.contentView.leadingAnchor constant:13.0],
        [servers.trailingAnchor constraintEqualToAnchor:panel.contentView.trailingAnchor constant:-13.0],
        [servers.heightAnchor constraintEqualToConstant:220.0],

        [closeButton.topAnchor constraintEqualToAnchor:servers.bottomAnchor constant:12.0],
        [closeButton.centerXAnchor constraintEqualToAnchor:panel.contentView.centerXAnchor],
        [closeButton.widthAnchor constraintEqualToConstant:126.0],
        [closeButton.heightAnchor constraintEqualToConstant:38.0],
        [closeButton.bottomAnchor constraintEqualToAnchor:panel.contentView.bottomAnchor constant:-12.0]
    ]];

    [cracked loadInviteCode:ADInviteCodeCracked];
    [published loadInviteCode:ADInviteCodePublished];

    self.view.alpha = 0.0;
    panel.transform = CGAffineTransformMakeScale(0.94, 0.94);
    [UIView animateWithDuration:0.32
                          delay:0.0
         usingSpringWithDamping:0.86
          initialSpringVelocity:0.35
                        options:UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.view.alpha = 1.0;
        panel.transform = CGAffineTransformIdentity;
    } completion:nil];
}

- (void)openInviteCode:(NSString *)code {
    NSString *invite = [ADInviteBaseURL stringByAppendingString:code];
    UIPasteboard.generalPasteboard.string = invite;

    [self closePanel];

    NSURL *url = [NSURL URLWithString:invite];
    if (!url) return;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.22 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        UIApplication *application = UIApplication.sharedApplication;
        if ([application respondsToSelector:@selector(openURL:options:completionHandler:)]) {
            [application openURL:url options:@{} completionHandler:nil];
        } else {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
            [application openURL:url];
#pragma clang diagnostic pop
        }
    });
}

- (void)closePanel {
    [UIView animateWithDuration:0.20 animations:^{
        self.view.alpha = 0.0;
        self.panel.transform = CGAffineTransformMakeScale(0.97, 0.97);
    } completion:^(BOOL finished) {
        (void)finished;
        ADOverlayWindow.hidden = YES;
        ADOverlayWindow.rootViewController = nil;
        ADOverlayWindow = nil;
        if (ADPreviousKeyWindow && !ADPreviousKeyWindow.hidden) {
            [ADPreviousKeyWindow makeKeyWindow];
        }
        ADPreviousKeyWindow = nil;
    }];
}

@end

#pragma mark - Launch trigger

@interface ADLaunchObserver : NSObject
- (void)applicationDidBecomeActive:(NSNotification *)notification;
@end

@implementation ADLaunchObserver

- (void)applicationDidBecomeActive:(NSNotification *)notification {
    (void)notification;
    if (ADDidPresent) return;

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.75 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (ADDidPresent) return;

        UIApplication *application = UIApplication.sharedApplication;
        if (application.applicationState != UIApplicationStateActive) return;

        NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
        if (!bundleID || [bundleID hasPrefix:@"com.apple."]) return;

        UIWindow *hostWindow = nil;
        for (UIWindow *window in application.windows) {
            if (window.isKeyWindow && !window.hidden) {
                hostWindow = window;
                break;
            }
        }
        if (!hostWindow) return;

        ADDidPresent = YES;
        ADPreviousKeyWindow = hostWindow;

        UIWindow *overlay = nil;
        if (@available(iOS 13.0, *)) {
            UIWindowScene *activeScene = nil;
            for (UIScene *scene in application.connectedScenes) {
                if ([scene isKindOfClass:[UIWindowScene class]] &&
                    scene.activationState == UISceneActivationStateForegroundActive) {
                    activeScene = (UIWindowScene *)scene;
                    break;
                }
            }
            if (activeScene) {
                overlay = [[UIWindow alloc] initWithWindowScene:activeScene];
            }
        }

        if (!overlay) {
            overlay = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
        }

        overlay.frame = hostWindow.bounds;
        overlay.windowLevel = UIWindowLevelAlert + 1.0;
        overlay.backgroundColor = UIColor.clearColor;
        overlay.rootViewController = [[ADOverlayController alloc] init];
        ADOverlayWindow = overlay;
        [overlay makeKeyAndVisible];
    });
}

@end

%ctor {
    @autoreleasepool {
        dispatch_async(dispatch_get_main_queue(), ^{
            static ADLaunchObserver *observer = nil;
            if (!observer) observer = [[ADLaunchObserver alloc] init];

            [[NSNotificationCenter defaultCenter] addObserver:observer
                                                     selector:@selector(applicationDidBecomeActive:)
                                                         name:UIApplicationDidBecomeActiveNotification
                                                       object:nil];

            if (UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
                [observer applicationDidBecomeActive:nil];
            }
        });
    }
}
