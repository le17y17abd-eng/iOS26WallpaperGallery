#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@interface WPGalleryController : NSObject
@property (nonatomic, weak) UIViewController *host;
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, strong) UIView *previewCard;
@property (nonatomic, strong) UILabel *pageLabel;
@property (nonatomic, strong) UIView *customizePanel;
@property (nonatomic, strong) UILabel *clockLabel;
@property (nonatomic) NSInteger page;
- (instancetype)initWithHost:(UIViewController *)host;
- (void)showGallery;
- (void)handleLongPress:(UILongPressGestureRecognizer *)gesture;
- (void)hideGallery;
@end

@implementation WPGalleryController

- (instancetype)initWithHost:(UIViewController *)host {
    self = [super init];
    if (self) {
        _host = host;
        _page = 0;
    }
    return self;
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) [self showGallery];
}

- (void)showGallery {
    if (self.overlay || !self.host.isViewLoaded) return;

    UIView *root = self.host.view;
    CGRect bounds = root.bounds;
    UIView *panel = [[UIView alloc] initWithFrame:bounds];
    panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    panel.backgroundColor = [UIColor colorWithWhite:0.025 alpha:0.97];
    panel.alpha = 0;

    UIBlurEffect *effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:effect];
    blur.frame = panel.bounds;
    blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [panel addSubview:blur];

    CGFloat width = CGRectGetWidth(bounds);
    UILabel *heading = [[UILabel alloc] initWithFrame:CGRectMake(22, 58, width - 44, 38)];
    heading.text = @"الخلفيات";
    heading.textColor = UIColor.whiteColor;
    heading.font = [UIFont systemFontOfSize:28 weight:UIFontWeightBold];
    [panel addSubview:heading];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectMake(23, 98, width - 46, 24)];
    hint.text = @"اختر خلفية لمعاينتها";
    hint.textColor = [UIColor colorWithWhite:1 alpha:0.7];
    hint.font = [UIFont systemFontOfSize:13];
    [panel addSubview:hint];

    CGFloat cardWidth = width - 60;
    CGFloat cardHeight = CGRectGetHeight(bounds) - 165;
    CGFloat cardY = 24;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((width-cardWidth)/2, cardY, cardWidth, cardHeight)];
    card.layer.cornerRadius = 27;
    card.clipsToBounds = YES;
    card.layer.borderWidth = 1;
    card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;

    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = card.bounds;
    gradient.colors = [self colorsForPage:0];
    gradient.startPoint = CGPointMake(0.1, 0);
    gradient.endPoint = CGPointMake(0.9, 1);
    [card.layer addSublayer:gradient];

    UILabel *clock = [[UILabel alloc] initWithFrame:CGRectMake(0, cardHeight * 0.27, cardWidth, 82)];
    clock.text = @"9:41";
    clock.textAlignment = NSTextAlignmentCenter;
    clock.textColor = [UIColor colorWithWhite:1 alpha:0.95];
    clock.font = [UIFont systemFontOfSize:65 weight:UIFontWeightThin];
    [card addSubview:clock];
    self.clockLabel = clock;

    UILabel *date = [[UILabel alloc] initWithFrame:CGRectMake(0, CGRectGetMaxY(clock.frame), cardWidth, 26)];
    date.text = @"الثلاثاء، 28 نوفمبر";
    date.textAlignment = NSTextAlignmentCenter;
    date.textColor = UIColor.whiteColor;
    date.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [card addSubview:date];
    [panel addSubview:card];
    self.previewCard = card;

    UISwipeGestureRecognizer *swipeLeft = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(nextPage)];
    swipeLeft.direction = UISwipeGestureRecognizerDirectionLeft;
    swipeLeft.cancelsTouchesInView = NO;
    [card addGestureRecognizer:swipeLeft];

    UISwipeGestureRecognizer *swipeRight = [[UISwipeGestureRecognizer alloc] initWithTarget:self action:@selector(previousPage)];
    swipeRight.direction = UISwipeGestureRecognizerDirectionRight;
    swipeRight.cancelsTouchesInView = NO;
    [card addGestureRecognizer:swipeRight];

    CGFloat controlsY = CGRectGetMaxY(card.frame) + 3;
    self.pageLabel = [[UILabel alloc] initWithFrame:CGRectMake(22, controlsY, width - 44, 20)];
    self.pageLabel.text = @"1 من 3";
    self.pageLabel.textAlignment = NSTextAlignmentCenter;
    self.pageLabel.textColor = [UIColor colorWithWhite:1 alpha:0.7];
    self.pageLabel.font = [UIFont systemFontOfSize:12];
    [panel addSubview:self.pageLabel];

    CGFloat bottomY = CGRectGetHeight(bounds) - 58;
    CGFloat bottomHalf = (width - 58) / 2;
    UIButton *customize = [self button:@"تخصيص" frame:CGRectMake(22, bottomY, bottomHalf, 42) action:@selector(showCustomizeInfo)];
    customize.backgroundColor = [UIColor colorWithWhite:1 alpha:0.23];
    [panel addSubview:customize];

    UIButton *close = [self button:@"إغلاق" frame:CGRectMake(width/2 + 7, bottomY, bottomHalf, 42) action:@selector(hideGallery)];
    [panel addSubview:close];

    self.overlay = panel;
    [root addSubview:panel];
    [UIView animateWithDuration:0.2 animations:^{ panel.alpha = 1; }];
}

- (NSArray *)colorsForPage:(NSInteger)page {
    if (page == 1) return @[
        (__bridge id)[UIColor colorWithRed:0.95 green:0.34 blue:0.20 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.66 green:0.16 blue:0.36 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.16 green:0.10 blue:0.32 alpha:1].CGColor
    ];
    if (page == 2) return @[
        (__bridge id)[UIColor colorWithRed:0.03 green:0.48 blue:0.36 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.04 green:0.28 blue:0.44 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.16 green:0.12 blue:0.34 alpha:1].CGColor
    ];
    return @[
        (__bridge id)[UIColor colorWithRed:0.12 green:0.30 blue:0.64 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.43 green:0.20 blue:0.59 alpha:1].CGColor,
        (__bridge id)[UIColor colorWithRed:0.91 green:0.48 blue:0.38 alpha:1].CGColor
    ];
}

- (UIButton *)button:(NSString *)title frame:(CGRect)frame action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    button.layer.cornerRadius = 17;
    button.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)previousPage {
    self.page = (self.page + 2) % 3;
    [self updatePage];
}

- (void)nextPage {
    self.page = (self.page + 1) % 3;
    [self updatePage];
}

- (void)updatePage {
    CAGradientLayer *gradient = (CAGradientLayer *)self.previewCard.layer.sublayers.firstObject;
    if ([gradient isKindOfClass:[CAGradientLayer class]]) {
        gradient.colors = [self colorsForPage:self.page];
    }
    NSArray *names = @[@"الأزرق البنفسجي", @"الغروب", @"الزمردي"];
    self.pageLabel.text = [NSString stringWithFormat:@"%ld من 3 — %@", (long)self.page + 1, names[self.page]];
}

- (void)showCustomizeInfo {
    if (!self.overlay || self.customizePanel) return;

    UIView *sheet = [[UIView alloc] initWithFrame:CGRectMake(24, 0, self.overlay.bounds.size.width - 48, 190)];
    sheet.center = CGPointMake(CGRectGetMidX(self.overlay.bounds), CGRectGetMidY(self.overlay.bounds));
    sheet.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    sheet.backgroundColor = [UIColor colorWithWhite:0.10 alpha:0.98];
    sheet.layer.cornerRadius = 24;
    sheet.layer.borderWidth = 1;
    sheet.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 22, sheet.bounds.size.width - 32, 30)];
    title.text = @"تخصيص الخلفية";
    title.textAlignment = NSTextAlignmentCenter;
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    [sheet addSubview:title];

    UILabel *message = [[UILabel alloc] initWithFrame:CGRectMake(18, 58, sheet.bounds.size.width - 36, 28)];
    message.text = @"نمط الساعة في المعاينة";
    message.textAlignment = NSTextAlignmentCenter;
    message.textColor = [UIColor colorWithWhite:1 alpha:0.78];
    message.font = [UIFont systemFontOfSize:14];
    [sheet addSubview:message];

    UIButton *thin = [self button:@"رفيع" frame:CGRectMake(18, 94, (sheet.bounds.size.width - 48)/2, 40) action:@selector(setThinClock)];
    UIButton *bold = [self button:@"عريض" frame:CGRectMake(30 + (sheet.bounds.size.width - 48)/2, 94, (sheet.bounds.size.width - 48)/2, 40) action:@selector(setBoldClock)];
    [sheet addSubview:thin];
    [sheet addSubview:bold];

    UIButton *done = [self button:@"تم" frame:CGRectMake(18, 144, sheet.bounds.size.width - 36, 34) action:@selector(dismissCustomizeInfo)];
    done.backgroundColor = [UIColor colorWithWhite:1 alpha:0.20];
    [sheet addSubview:done];

    self.customizePanel = sheet;
    [self.overlay addSubview:sheet];
    sheet.alpha = 0;
    [UIView animateWithDuration:0.18 animations:^{ sheet.alpha = 1; }];
}

- (void)setThinClock {
    self.clockLabel.font = [UIFont systemFontOfSize:65 weight:UIFontWeightThin];
}

- (void)setBoldClock {
    self.clockLabel.font = [UIFont systemFontOfSize:65 weight:UIFontWeightMedium];
}

- (void)dismissCustomizeInfo {
    UIView *sheet = self.customizePanel;
    if (!sheet) return;
    self.customizePanel = nil;
    [UIView animateWithDuration:0.15 animations:^{ sheet.alpha = 0; }
                     completion:^(BOOL finished) { [sheet removeFromSuperview]; }];
}

- (void)hideGallery {
    self.customizePanel = nil;
    UIView *old = self.overlay;
    if (!old) return;
    self.overlay = nil;
    self.previewCard = nil;
    self.pageLabel = nil;
    self.clockLabel = nil;
    [UIView animateWithDuration:0.16 animations:^{ old.alpha = 0; }
                     completion:^(BOOL finished) { [old removeFromSuperview]; }];
}
@end

static char kWPGalleryControllerKey;

%hook CSCoverSheetViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    WPGalleryController *controller = objc_getAssociatedObject(self, &kWPGalleryControllerKey);
    if (!controller) {
        controller = [[WPGalleryController alloc] initWithHost:(UIViewController *)self];
        objc_setAssociatedObject(self, &kWPGalleryControllerKey, controller, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc]
            initWithTarget:controller action:@selector(handleLongPress:)];
        press.minimumPressDuration = 0.8;
        press.cancelsTouchesInView = NO;
        [((UIViewController *)self).view addGestureRecognizer:press];
        objc_setAssociatedObject(self, "WPGalleryLongPress", press, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)viewWillDisappear:(BOOL)animated {
    WPGalleryController *controller = objc_getAssociatedObject(self, &kWPGalleryControllerKey);
    [controller hideGallery];
    %orig;
}

%end
