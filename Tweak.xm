#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>
#import <objc/runtime.h>

@interface WPGalleryController : NSObject <UIScrollViewDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, weak) UIViewController *host;
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, strong) UIScrollView *carousel;
@property (nonatomic, strong) UIPageControl *pageControl;
@property (nonatomic, strong) UIView *customizePanel;
@property (nonatomic, strong) UILabel *clockLabel;
@property (nonatomic, strong) NSMutableArray<UIImage *> *customImages;
@property (nonatomic) NSInteger page;
@property (nonatomic) BOOL isPickingImage;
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
        _customImages = [NSMutableArray array];
    }
    return self;
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) [self showGallery];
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

- (NSInteger)numberOfWallpapers {
    return 3 + self.customImages.count;
}

- (UIView *)wallpaperCardAtIndex:(NSInteger)index width:(CGFloat)width height:(CGFloat)height {
    CGFloat screenW = CGRectGetWidth(self.overlay.bounds);
    CGFloat stride = screenW * 0.78;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake((screenW-width)/2 + index*stride, 0, width, height)];
    card.backgroundColor = UIColor.blackColor;
    card.layer.cornerRadius = 25;
    card.clipsToBounds = YES;
    card.layer.borderWidth = 1;
    card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;

    if (index >= 3 && index - 3 < self.customImages.count) {
        UIImageView *photo = [[UIImageView alloc] initWithFrame:card.bounds];
        photo.image = self.customImages[index - 3];
        photo.contentMode = UIViewContentModeScaleAspectFill;
        photo.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [card addSubview:photo];
    } else {
        CAGradientLayer *gradient = [CAGradientLayer layer];
        gradient.frame = card.bounds;
        gradient.colors = [self colorsForPage:index % 3];
        gradient.startPoint = CGPointMake(0.1, 0);
        gradient.endPoint = CGPointMake(0.9, 1);
        [card.layer addSublayer:gradient];
    }

    UILabel *date = [[UILabel alloc] initWithFrame:CGRectMake(8, height*0.205, width-16, 24)];
    date.text = @"الثلاثاء، 28 نوفمبر";
    date.textAlignment = NSTextAlignmentCenter;
    date.textColor = [UIColor colorWithWhite:1 alpha:0.95];
    date.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [card addSubview:date];

    UILabel *clock = [[UILabel alloc] initWithFrame:CGRectMake(0, height*0.245, width, 86)];
    clock.text = @"9:41";
    clock.textAlignment = NSTextAlignmentCenter;
    clock.textColor = UIColor.whiteColor;
    clock.font = [UIFont systemFontOfSize:66 weight:UIFontWeightThin];
    [card addSubview:clock];
    if (index == self.page) self.clockLabel = clock;

    return card;
}

- (void)showGallery {
    if (self.overlay || !self.host.isViewLoaded) return;
    UIView *root = self.host.view;
    CGRect bounds = root.bounds;

    UIView *panel = [[UIView alloc] initWithFrame:bounds];
    panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    panel.backgroundColor = [UIColor colorWithWhite:0.015 alpha:0.96];
    panel.alpha = 0;

    UIVisualEffectView *blur = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    blur.frame = panel.bounds;
    blur.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [panel addSubview:blur];
    self.overlay = panel;

    CGFloat screenW = CGRectGetWidth(bounds);
    CGFloat screenH = CGRectGetHeight(bounds);
    CGFloat cardW = screenW * 0.74;
    CGFloat cardH = MIN(screenH * 0.70, 505);
    CGFloat cardY = MAX(52, (screenH-cardH)/2 - 22);

    UIScrollView *carousel = [[UIScrollView alloc] initWithFrame:CGRectMake(0, cardY, screenW, cardH)];
    carousel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    carousel.pagingEnabled = NO;
    carousel.decelerationRate = UIScrollViewDecelerationRateFast;
    carousel.showsHorizontalScrollIndicator = NO;
    carousel.clipsToBounds = YES;
    carousel.delegate = self;
    CGFloat stride = screenW * 0.78;
    carousel.contentSize = CGSizeMake(screenW + MAX(0, [self numberOfWallpapers]-1) * stride, cardH);
    self.carousel = carousel;
    [panel addSubview:carousel];

    for (NSInteger i = 0; i < [self numberOfWallpapers]; i++) {
        UIView *card = [self wallpaperCardAtIndex:i width:cardW height:cardH];
        [carousel addSubview:card];
    }
    carousel.contentOffset = CGPointMake(self.page * stride, 0);

    UIPageControl *dots = [[UIPageControl alloc] initWithFrame:CGRectMake(20, CGRectGetMaxY(carousel.frame)+4, screenW-40, 22)];
    dots.numberOfPages = [self numberOfWallpapers];
    dots.currentPage = self.page;
    dots.currentPageIndicatorTintColor = UIColor.whiteColor;
    dots.pageIndicatorTintColor = [UIColor colorWithWhite:1 alpha:0.32];
    [dots addTarget:self action:@selector(pageDotChanged:) forControlEvents:UIControlEventValueChanged];
    self.pageControl = dots;
    [panel addSubview:dots];

    CGFloat bottomY = screenH - 62;
    UIButton *customize = [self button:@"Customize" frame:CGRectMake((screenW-145)/2, bottomY, 145, 42) action:@selector(showCustomize)];
    customize.layer.cornerRadius = 21;
    customize.backgroundColor = [UIColor colorWithWhite:1 alpha:0.20];
    [panel addSubview:customize];

    UIButton *add = [self button:@"＋" frame:CGRectMake(screenW-24-46, bottomY, 46, 42) action:@selector(addWallpaper)];
    add.titleLabel.font = [UIFont systemFontOfSize:26 weight:UIFontWeightLight];
    add.layer.cornerRadius = 21;
    add.backgroundColor = [UIColor colorWithWhite:1 alpha:0.20];
    [panel addSubview:add];

    [root addSubview:panel];
    [UIView animateWithDuration:0.22 animations:^{ panel.alpha = 1; }];
}

- (UIButton *)button:(NSString *)title frame:(CGRect)frame action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = frame;
    button.layer.cornerRadius = 16;
    button.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)scrollViewWillEndDragging:(UIScrollView *)scrollView withVelocity:(CGPoint)velocity targetContentOffset:(inout CGPoint *)targetContentOffset {
    CGFloat stride = CGRectGetWidth(scrollView.bounds) * 0.78;
    NSInteger targetPage = (NSInteger)round(targetContentOffset->x / stride);
    targetPage = MAX(0, MIN(targetPage, [self numberOfWallpapers]-1));
    targetContentOffset->x = targetPage * stride;
}

- (void)scrollViewDidEndDecelerating:(UIScrollView *)scrollView {
    [self updateCurrentPage];
}

- (void)scrollViewDidEndScrollingAnimation:(UIScrollView *)scrollView {
    [self updateCurrentPage];
}

- (void)updateCurrentPage {
    CGFloat width = CGRectGetWidth(self.carousel.bounds);
    if (width <= 0) return;
    self.page = (NSInteger)round(self.carousel.contentOffset.x / (width * 0.78));
    self.page = MAX(0, MIN(self.page, [self numberOfWallpapers]-1));
    self.pageControl.currentPage = self.page;
    self.clockLabel = nil;
}

- (void)pageDotChanged:(UIPageControl *)sender {
    [self.carousel setContentOffset:CGPointMake(sender.currentPage * CGRectGetWidth(self.carousel.bounds) * 0.78, 0) animated:YES];
}

- (void)addWallpaper {
    if (self.isPickingImage || !self.overlay) return;

    // PHPicker is presented by the system in a separate process, avoiding
    // the legacy UIImagePickerController crash when invoked from SpringBoard.
    PHPickerConfiguration *configuration = [[PHPickerConfiguration alloc] init];
    configuration.filter = PHPickerFilter.imagesFilter;
    configuration.selectionLimit = 1;

    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:configuration];
    picker.delegate = self;
    self.isPickingImage = YES;
    [self.host presentViewController:picker animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:^{ self.isPickingImage = NO; }];

    if (results.count == 0) return;
    NSItemProvider *provider = results.firstObject.itemProvider;
    if (![provider canLoadObjectOfClass:UIImage.class]) return;

    [provider loadObjectOfClass:UIImage.class completionHandler:^(id<NSItemProviderReading> object, NSError *error) {
        if (![object isKindOfClass:UIImage.class] || error) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!self.overlay) return;
            [self.customImages addObject:(UIImage *)object];
            self.page = [self numberOfWallpapers]-1;
            [self rebuildCarousel];
        });
    }];
}

- (void)rebuildCarousel {
    if (!self.overlay) return;
    CGFloat screenW = CGRectGetWidth(self.overlay.bounds);
    CGFloat cardW = screenW * 0.74;
    CGFloat cardH = CGRectGetHeight(self.carousel.bounds);
    for (UIView *view in self.carousel.subviews) [view removeFromSuperview];
    CGFloat stride = screenW * 0.78;
    self.carousel.contentSize = CGSizeMake(screenW + MAX(0, [self numberOfWallpapers]-1) * stride, cardH);
    for (NSInteger i = 0; i < [self numberOfWallpapers]; i++) {
        [self.carousel addSubview:[self wallpaperCardAtIndex:i width:cardW height:cardH]];
    }
    self.pageControl.numberOfPages = [self numberOfWallpapers];
    self.pageControl.currentPage = self.page;
    [self.carousel setContentOffset:CGPointMake(self.page * stride, 0) animated:NO];
}

- (void)showCustomize {
    if (!self.overlay || self.customizePanel) return;
    CGFloat width = CGRectGetWidth(self.overlay.bounds);
    CGFloat height = CGRectGetHeight(self.overlay.bounds);
    UIView *sheet = [[UIView alloc] initWithFrame:CGRectMake(20, 0, width-40, 220)];
    sheet.center = CGPointMake(width/2, height/2);
    sheet.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.97];
    sheet.layer.cornerRadius = 25;
    sheet.layer.borderWidth = 1;
    sheet.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 18, sheet.bounds.size.width-32, 30)];
    title.text = @"Customize Lock Screen";
    title.textAlignment = NSTextAlignmentCenter;
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
    [sheet addSubview:title];

    UILabel *fontTitle = [[UILabel alloc] initWithFrame:CGRectMake(18, 57, sheet.bounds.size.width-36, 22)];
    fontTitle.text = @"Clock Style";
    fontTitle.textColor = [UIColor colorWithWhite:1 alpha:0.8];
    fontTitle.font = [UIFont systemFontOfSize:13];
    [sheet addSubview:fontTitle];

    UIButton *thin = [self button:@"Thin" frame:CGRectMake(18, 86, (sheet.bounds.size.width-48)/2, 42) action:@selector(setThinClock)];
    UIButton *bold = [self button:@"Bold" frame:CGRectMake(30+(sheet.bounds.size.width-48)/2, 86, (sheet.bounds.size.width-48)/2, 42) action:@selector(setBoldClock)];
    [sheet addSubview:thin];
    [sheet addSubview:bold];

    UIButton *done = [self button:@"Done" frame:CGRectMake(18, 157, sheet.bounds.size.width-36, 42) action:@selector(dismissCustomize)];
    done.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22];
    [sheet addSubview:done];

    self.customizePanel = sheet;
    [self.overlay addSubview:sheet];
    sheet.alpha = 0;
    [UIView animateWithDuration:0.18 animations:^{ sheet.alpha = 1; }];
}

- (void)showFocusOptions {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Focus" message:@"اختيار وضع التركيز" preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSString *name in @[@"عدم الإزعاج", @"شخصي", @"العمل", @"إلغاء"]) {
        UIAlertActionStyle style = [name isEqualToString:@"إلغاء"] ? UIAlertActionStyleCancel : UIAlertActionStyleDefault;
        [alert addAction:[UIAlertAction actionWithTitle:name style:style handler:nil]];
    }
    [self.host presentViewController:alert animated:YES completion:nil];
}

- (void)setThinClock {
    for (UIView *view in self.carousel.subviews) {
        for (UIView *sub in view.subviews) {
            if ([sub isKindOfClass:[UILabel class]] && [((UILabel *)sub).text isEqualToString:@"9:41"]) {
                ((UILabel *)sub).font = [UIFont systemFontOfSize:66 weight:UIFontWeightThin];
            }
        }
    }
}

- (void)setBoldClock {
    for (UIView *view in self.carousel.subviews) {
        for (UIView *sub in view.subviews) {
            if ([sub isKindOfClass:[UILabel class]] && [((UILabel *)sub).text isEqualToString:@"9:41"]) {
                ((UILabel *)sub).font = [UIFont systemFontOfSize:66 weight:UIFontWeightMedium];
            }
        }
    }
}

- (void)dismissCustomize {
    UIView *sheet = self.customizePanel;
    self.customizePanel = nil;
    [UIView animateWithDuration:0.15 animations:^{ sheet.alpha = 0; } completion:^(BOOL finished) { [sheet removeFromSuperview]; }];
}

- (void)hideGallery {
    if (self.isPickingImage) return;
    self.customizePanel = nil;
    UIView *old = self.overlay;
    if (!old) return;
    self.overlay = nil;
    self.carousel = nil;
    self.pageControl = nil;
    self.clockLabel = nil;
    [UIView animateWithDuration:0.16 animations:^{ old.alpha = 0; } completion:^(BOOL finished) { [old removeFromSuperview]; }];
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
        UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:controller action:@selector(handleLongPress:)];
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
