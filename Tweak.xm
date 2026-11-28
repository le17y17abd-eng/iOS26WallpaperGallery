#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <dlfcn.h>

@interface WPGalleryController : NSObject <UIScrollViewDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, weak) UIViewController *host;
@property (nonatomic, strong) UIView *overlay;
@property (nonatomic, strong) UIScrollView *carousel;
@property (nonatomic, strong) UIPageControl *pageControl;
@property (nonatomic, strong) UIView *customizePanel;
@property (nonatomic, strong) UILabel *clockLabel;
@property (nonatomic, strong) UILabel *editorClockLabel;
@property (nonatomic, strong) UIView *editorPreview;
@property (nonatomic, strong) UIView *editorOptionsPanel;
@property (nonatomic) CGFloat editorClockSize;
@property (nonatomic, strong) NSMutableArray<UIImage *> *customImages;
@property (nonatomic) NSInteger page;
@property (nonatomic) BOOL isPickingImage;
@property (nonatomic) CGFloat editorClockWeight;
@property (nonatomic, strong) NSTimer *lockScreenKeepAwakeTimer;
@property (nonatomic, strong) UIButton *lockScreenButton;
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
        [self loadSavedCustomImages];
    }
    return self;
}

- (NSString *)customImagesDirectory {
    NSString *library = NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES).firstObject;
    return [library stringByAppendingPathComponent:@"iOS26WallpaperGallery/CustomWallpapers"];
}

- (void)loadSavedCustomImages {
    NSString *directory = [self customImagesDirectory];
    for (NSInteger index = 0; index < 100; index++) {
        NSString *path = [directory stringByAppendingPathComponent:[NSString stringWithFormat:@"wallpaper-%ld.png", (long)index]];
        UIImage *image = [UIImage imageWithContentsOfFile:path];
        if (!image) break;
        [self.customImages addObject:image];
    }
}

- (BOOL)saveCustomImage:(UIImage *)image {
    if (!image) return NO;
    NSString *directory = [self customImagesDirectory];
    NSError *error = nil;
    [[NSFileManager defaultManager] createDirectoryAtPath:directory
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:&error];
    if (error) return NO;
    NSString *path = [directory stringByAppendingPathComponent:
                      [NSString stringWithFormat:@"wallpaper-%lu.png", (unsigned long)self.customImages.count]];
    NSData *data = UIImagePNGRepresentation(image);
    return data && [data writeToFile:path options:NSDataWritingAtomic error:&error] && !error;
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
    card.layer.borderWidth = (index == self.page) ? 3.0 : 1.0;
    card.layer.borderColor = (index == self.page)
        ? [UIColor colorWithWhite:1 alpha:0.95].CGColor
        : [UIColor colorWithWhite:1 alpha:0.22].CGColor;
    card.tag = index;
    card.userInteractionEnabled = YES;

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(selectWallpaperCard:)];
    [card addGestureRecognizer:tap];

    UILabel *selectedMark = [[UILabel alloc] initWithFrame:CGRectMake(width-42, 12, 30, 30)];
    selectedMark.tag = 26027;
    selectedMark.text = @"✓";
    selectedMark.textAlignment = NSTextAlignmentCenter;
    selectedMark.textColor = UIColor.whiteColor;
    selectedMark.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    selectedMark.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.72];
    selectedMark.layer.cornerRadius = 15;
    selectedMark.clipsToBounds = YES;
    selectedMark.hidden = (index != self.page);
    [card addSubview:selectedMark];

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
    [self updateWallpaperSelectionAppearance];
}

- (UIImage *)wallpaperImageAtIndex:(NSInteger)index {
    if (index >= 3 && index - 3 < self.customImages.count) return self.customImages[index - 3];

    CGSize size = CGSizeMake(750, 1334);
    UIGraphicsBeginImageContextWithOptions(size, YES, 1.0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    if (!context) { UIGraphicsEndImageContext(); return nil; }

    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = CGRectMake(0, 0, size.width, size.height);
    gradient.colors = [self colorsForPage:index % 3];
    gradient.startPoint = CGPointMake(0.1, 0);
    gradient.endPoint = CGPointMake(0.9, 1);
    [gradient renderInContext:context];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

- (void)showWallpaperApplyNotice:(NSString *)message {
    if (!self.overlay) return;
    NSInteger tag = 26029;
    [[self.overlay viewWithTag:tag] removeFromSuperview];
    UILabel *notice = [[UILabel alloc] initWithFrame:CGRectMake(18, CGRectGetHeight(self.overlay.bounds)-112, CGRectGetWidth(self.overlay.bounds)-36, 42)];
    notice.tag = tag;
    notice.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleWidth;
    notice.text = message;
    notice.textAlignment = NSTextAlignmentCenter;
    notice.textColor = UIColor.whiteColor;
    notice.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    notice.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.94];
    notice.layer.cornerRadius = 14;
    notice.clipsToBounds = YES;
    [self.overlay addSubview:notice];
    notice.alpha = 0;
    [UIView animateWithDuration:0.18 animations:^{ notice.alpha = 1; }];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (notice.superview) [UIView animateWithDuration:0.18 animations:^{ notice.alpha = 0; } completion:^(BOOL finished) { [notice removeFromSuperview]; }];
    });
}

- (BOOL)applyWallpaperImageToLockScreen:(UIImage *)image {
    // Disabled temporarily: the private SpringBoard wallpaper function's
    // ABI is not verified on iOS 15.8.8 and invoking it can crash SpringBoard.
    // Keep selection limited to the in-gallery preview until a safe API is confirmed.
    return NO;
}

- (void)selectWallpaperCard:(UITapGestureRecognizer *)gesture {
    if (gesture.state != UIGestureRecognizerStateEnded) return;
    UIView *card = gesture.view;
    if (!card || card.tag < 0 || card.tag >= [self numberOfWallpapers]) return;

    self.page = card.tag;
    self.pageControl.currentPage = self.page;
    CGFloat stride = CGRectGetWidth(self.carousel.bounds) * 0.78;
    [self.carousel setContentOffset:CGPointMake(self.page * stride, 0) animated:YES];
    [self updateWallpaperSelectionAppearance];

    UIImage *image = [self wallpaperImageAtIndex:self.page];
    if (!image) {
        [self showWallpaperApplyNotice:@"تعذر تجهيز هذه الخلفية"];
        return;
    }
    BOOL applied = [self applyWallpaperImageToLockScreen:image];
    [self showWallpaperApplyNotice:applied ? @"تم اختيار الخلفية للمعاينة فقط؛ تطبيقها على النظام غير متاح حالياً" : @"خدمة تطبيق الخلفية غير متاحة على هذا النظام"];
}

- (void)updateWallpaperSelectionAppearance {
    for (UIView *card in self.carousel.subviews) {
        if (![card isKindOfClass:[UIView class]] || card.tag < 0 || card.tag >= [self numberOfWallpapers]) continue;
        BOOL selected = (card.tag == self.page);
        card.layer.borderWidth = selected ? 3.0 : 1.0;
        card.layer.borderColor = selected
            ? [UIColor colorWithWhite:1 alpha:0.95].CGColor
            : [UIColor colorWithWhite:1 alpha:0.22].CGColor;
        UIView *mark = [card viewWithTag:26027];
        mark.hidden = !selected;
    }
}

- (void)pageDotChanged:(UIPageControl *)sender {
    [self.carousel setContentOffset:CGPointMake(sender.currentPage * CGRectGetWidth(self.carousel.bounds) * 0.78, 0) animated:YES];
}

- (void)addWallpaper {
    if (!self.overlay || self.isPickingImage) return;

    if (@available(iOS 14.0, *)) {
        if (!self.host || !self.host.view.window) {
            [self showWallpaperApplyNotice:@"تعذر فتح منتقي الصور الآن"];
            return;
        }

        PHPickerConfiguration *configuration = [[PHPickerConfiguration alloc] init];
        configuration.filter = PHPickerFilter.imagesFilter;
        configuration.selectionLimit = 1;

        PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:configuration];
        picker.delegate = self;
        self.isPickingImage = YES;
        [self.host presentViewController:picker animated:YES completion:nil];
    } else {
        [self showWallpaperApplyNotice:@"منتقي الصور يحتاج iOS 14 أو أحدث"];
    }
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
            UIImage *pickedImage = (UIImage *)object;
            BOOL saved = [self saveCustomImage:pickedImage];
            [self.customImages addObject:pickedImage];
            self.page = [self numberOfWallpapers]-1;
            [self rebuildCarousel];
            if (!saved) [self showWallpaperApplyNotice:@"أضيفت الصورة مؤقتاً، لكن تعذر حفظها"];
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

- (void)refreshLockScreenIdleTimer {
    // SpringBoard owns the Lock Screen backlight timer; UIApplication is not
    // the reliable receiver for this private SpringBoard operation.
    Class backlightClass = objc_getClass("SBBacklightController");
    SEL sharedSelector = NSSelectorFromString(@"sharedInstance");
    id backlight = nil;
    if (backlightClass && [backlightClass respondsToSelector:sharedSelector]) {
        backlight = ((id (*)(id, SEL))objc_msgSend)(backlightClass, sharedSelector);
    }
    SEL resetSelector = NSSelectorFromString(@"resetIdleTimerAndUndim:");
    if (backlight && [backlight respondsToSelector:resetSelector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(backlight, resetSelector, YES);
    }
}

- (void)startLockScreenKeepAwake {
    [self.lockScreenKeepAwakeTimer invalidate];
    self.lockScreenKeepAwakeTimer = nil;
    [self refreshLockScreenIdleTimer];
    NSTimer *timer = [NSTimer timerWithTimeInterval:2.0 target:self selector:@selector(refreshLockScreenIdleTimer) userInfo:nil repeats:YES];
    self.lockScreenKeepAwakeTimer = timer;
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

- (void)stopLockScreenKeepAwake {
    [self.lockScreenKeepAwakeTimer invalidate];
    self.lockScreenKeepAwakeTimer = nil;
}

- (void)showCustomize {
    if (!self.overlay || self.customizePanel) return;

    CGFloat width = CGRectGetWidth(self.overlay.bounds);
    CGFloat height = CGRectGetHeight(self.overlay.bounds);
    UIView *editor = [[UIView alloc] initWithFrame:self.overlay.bounds];
    editor.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    editor.backgroundColor = [UIColor colorWithWhite:0.025 alpha:0.99];
    self.customizePanel = editor;
    self.editorClockSize = 66;
    self.editorClockWeight = UIFontWeightThin;
    [self startLockScreenKeepAwake];

    // Top navigation: Cancel / title / Done.
    UIButton *cancel = [self button:@"Cancel" frame:CGRectMake(14, 42, 76, 38) action:@selector(dismissCustomize)];
    cancel.backgroundColor = UIColor.clearColor;
    UIVisualEffectView *cancelGlass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    cancelGlass.frame = cancel.bounds;
    cancelGlass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    cancelGlass.userInteractionEnabled = NO;
    cancelGlass.layer.cornerRadius = 19;
    cancelGlass.clipsToBounds = YES;
    [cancel insertSubview:cancelGlass atIndex:0];
    cancel.layer.cornerRadius = 19;
    cancel.layer.borderWidth = 1;
    cancel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.28].CGColor;
    [editor addSubview:cancel];

    UILabel *heading = [[UILabel alloc] initWithFrame:CGRectMake(92, 42, width-184, 38)];
    heading.text = @"Customize";
    heading.textAlignment = NSTextAlignmentCenter;
    heading.textColor = UIColor.whiteColor;
    heading.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    [editor addSubview:heading];

    UIButton *done = [self button:@"Done" frame:CGRectMake(width-90, 42, 76, 38) action:@selector(dismissCustomize)];
    done.backgroundColor = UIColor.clearColor;
    UIVisualEffectView *doneGlass = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
    doneGlass.frame = done.bounds;
    doneGlass.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    doneGlass.userInteractionEnabled = NO;
    doneGlass.layer.cornerRadius = 19;
    doneGlass.clipsToBounds = YES;
    [done insertSubview:doneGlass atIndex:0];
    done.layer.cornerRadius = 19;
    done.layer.borderWidth = 1;
    done.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.28].CGColor;
    [editor addSubview:done];

    // Lock Screen preview.
    // iPhone 7 display ratio: 375 x 667 points (portrait).
    // Use a full-width 9:16 portrait wallpaper preview, not a square card.
    CGFloat previewW = width - 24;
    CGFloat previewH = previewW * (16.0 / 9.0);
    CGFloat previewY = 88;
    CGFloat availableH = height - previewY - 82;
    if (previewH > availableH) {
        previewH = availableH;
        previewW = previewH * (9.0 / 16.0);
    }
    UIView *preview = [[UIView alloc] initWithFrame:CGRectMake((width-previewW)/2, previewY, previewW, previewH)];
    preview.backgroundColor = UIColor.blackColor;
    preview.layer.cornerRadius = 22;
    preview.clipsToBounds = YES;
    preview.layer.borderWidth = 1;
    preview.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;
    self.editorPreview = preview;

    if (self.page >= 3 && self.page-3 < self.customImages.count) {
        UIImageView *image = [[UIImageView alloc] initWithFrame:preview.bounds];
        image.image = self.customImages[self.page-3];
        image.contentMode = UIViewContentModeScaleAspectFill;
        image.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [preview addSubview:image];
    } else {
        CAGradientLayer *gradient = [CAGradientLayer layer];
        gradient.frame = preview.bounds;
        gradient.colors = [self colorsForPage:self.page % 3];
        gradient.startPoint = CGPointMake(0.1, 0);
        gradient.endPoint = CGPointMake(0.9, 1);
        [preview.layer addSublayer:gradient];
    }

    UILabel *date = [[UILabel alloc] initWithFrame:CGRectMake(12, previewH*0.205, previewW-24, 24)];
    date.text = @"Tuesday, November 28";
    date.textAlignment = NSTextAlignmentCenter;
    date.textColor = UIColor.whiteColor;
    date.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [preview addSubview:date];

    UILabel *clock = [[UILabel alloc] initWithFrame:CGRectMake(0, previewH*0.235, previewW, 112)];
    clock.text = @"9:41";
    clock.textAlignment = NSTextAlignmentCenter;
    clock.textColor = UIColor.whiteColor;
    clock.adjustsFontSizeToFitWidth = YES;
    clock.minimumScaleFactor = 0.65;
    clock.font = [UIFont fontWithName:@"AvenirNext-UltraLight" size:self.editorClockSize] ?: [UIFont systemFontOfSize:self.editorClockSize weight:UIFontWeightThin];
    clock.userInteractionEnabled = YES;
    self.editorClockLabel = clock;
    [preview addSubview:clock];

    UIButton *clockTap = [UIButton buttonWithType:UIButtonTypeCustom];
    clockTap.frame = CGRectMake(12, previewH*0.225, previewW-24, 120);
    [clockTap addTarget:self action:@selector(toggleClockOptions) forControlEvents:UIControlEventTouchUpInside];
    [preview addSubview:clockTap];

    UILabel *widgetHint = [[UILabel alloc] initWithFrame:CGRectMake(18, previewH*0.60, previewW-36, 36)];
    widgetHint.text = @"＋  Add Widgets";
    widgetHint.textAlignment = NSTextAlignmentCenter;
    widgetHint.textColor = [UIColor colorWithWhite:1 alpha:0.9];
    widgetHint.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    widgetHint.layer.cornerRadius = 12;
    widgetHint.layer.borderWidth = 1;
    widgetHint.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.38].CGColor;
    widgetHint.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    widgetHint.userInteractionEnabled = YES;
    [preview addSubview:widgetHint];
    UIButton *widgetTap = [UIButton buttonWithType:UIButtonTypeCustom];
    widgetTap.frame = widgetHint.frame;
    [widgetTap addTarget:self action:@selector(showWidgetNotice) forControlEvents:UIControlEventTouchUpInside];
    [preview addSubview:widgetTap];

    UILabel *bottomHint = [[UILabel alloc] initWithFrame:CGRectMake(0, previewH-48, previewW, 30)];
    bottomHint.text = @"●                         ●";
    bottomHint.textAlignment = NSTextAlignmentCenter;
    bottomHint.textColor = UIColor.whiteColor;
    bottomHint.font = [UIFont systemFontOfSize:18];
    [preview addSubview:bottomHint];
    [editor addSubview:preview];

    UIButton *wallpaper = [self button:@"Wallpaper" frame:CGRectMake(22, height-76, (width-58)/2, 42) action:@selector(showWallpaperNotice)];
    UIButton *lockScreen = [self button:@"Lock Screen" frame:CGRectMake(36+(width-58)/2, height-76, (width-58)/2, 42) action:@selector(selectLockScreenMode:)];
    self.lockScreenButton = lockScreen;
    wallpaper.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    lockScreen.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    [editor addSubview:wallpaper];
    [editor addSubview:lockScreen];

    [self.overlay addSubview:editor];
    editor.alpha = 0;
    [UIView animateWithDuration:0.2 animations:^{ editor.alpha = 1; }];
}

- (void)toggleClockOptions {
    if (self.editorOptionsPanel) {
        [self.editorOptionsPanel removeFromSuperview];
        self.editorOptionsPanel = nil;
        return;
    }
    CGFloat width = CGRectGetWidth(self.customizePanel.bounds);
    CGFloat height = CGRectGetHeight(self.customizePanel.bounds);
    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(14, height-248, width-28, 158)];
    panel.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.98];
    panel.layer.cornerRadius = 22;
    panel.layer.borderWidth = 1;
    panel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.2].CGColor;
    self.editorOptionsPanel = panel;

    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(14, 8, panel.bounds.size.width-28, 22)];
    label.text = @"Font & Color";
    label.textColor = UIColor.whiteColor;
    label.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [panel addSubview:label];

    NSArray *fonts = @[@"Thin", @"Regular", @"Bold"];
    for (NSInteger i=0; i<fonts.count; i++) {
        UIButton *font = [self button:fonts[i] frame:CGRectMake(12+i*((panel.bounds.size.width-48)/3+12), 36, (panel.bounds.size.width-48)/3, 34) action:@selector(selectClockFont:)];
        font.tag = i;
        [panel addSubview:font];
    }
    NSArray *colors = @[UIColor.whiteColor, [UIColor colorWithRed:0.35 green:0.72 blue:1 alpha:1], [UIColor colorWithRed:1 green:0.75 blue:0.35 alpha:1], [UIColor colorWithRed:1 green:0.42 blue:0.52 alpha:1], [UIColor colorWithRed:0.55 green:1 blue:0.72 alpha:1]];
    for (NSInteger i=0; i<colors.count; i++) {
        UIButton *swatch = [UIButton buttonWithType:UIButtonTypeSystem];
        swatch.frame = CGRectMake(20+i*42, 82, 30, 30);
        swatch.backgroundColor = colors[i];
        swatch.layer.cornerRadius = 15;
        swatch.layer.borderWidth = 1;
        swatch.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.8].CGColor;
        swatch.tag = i;
        [swatch addTarget:self action:@selector(selectClockColor:) forControlEvents:UIControlEventTouchUpInside];
        [panel addSubview:swatch];
    }
    UISlider *size = [[UISlider alloc] initWithFrame:CGRectMake(18, 119, panel.bounds.size.width-36, 26)];
    size.minimumValue = 40;
    size.maximumValue = 100;
    size.value = self.editorClockSize;
    [size addTarget:self action:@selector(changeClockSize:) forControlEvents:UIControlEventValueChanged];
    [panel addSubview:size];

    [self.customizePanel addSubview:panel];
}

- (void)selectClockFont:(UIButton *)sender {
    if (!self.editorClockLabel) return;
    NSArray<NSNumber *> *weights = @[@(UIFontWeightThin), @(UIFontWeightRegular), @(UIFontWeightBold)];
    NSInteger index = MAX(0, MIN(sender.tag, (NSInteger)weights.count-1));
    self.editorClockWeight = weights[index].doubleValue;
    NSArray<NSString *> *fontNames = @[@"AvenirNext-UltraLight", @"AvenirNext-Regular", @"AvenirNext-Bold"];
    UIFont *chosenFont = [UIFont fontWithName:fontNames[index] size:self.editorClockSize];
    self.editorClockLabel.font = chosenFont ?: [UIFont systemFontOfSize:self.editorClockSize weight:self.editorClockWeight];
    [self.editorClockLabel setNeedsLayout];
    [self.editorClockLabel.superview setNeedsLayout];
}

- (void)selectClockColor:(UIButton *)sender {
    NSArray *colors = @[UIColor.whiteColor, [UIColor colorWithRed:0.35 green:0.72 blue:1 alpha:1], [UIColor colorWithRed:1 green:0.75 blue:0.35 alpha:1], [UIColor colorWithRed:1 green:0.42 blue:0.52 alpha:1], [UIColor colorWithRed:0.55 green:1 blue:0.72 alpha:1]];
    if (self.editorClockLabel && sender.tag >= 0 && sender.tag < (NSInteger)colors.count) self.editorClockLabel.textColor = colors[sender.tag];
}

- (void)changeClockSize:(UISlider *)sender {
    self.editorClockSize = sender.value;
    if (self.editorClockLabel) {
        NSArray<NSString *> *fontNames = @[@"AvenirNext-UltraLight", @"AvenirNext-Regular", @"AvenirNext-Bold"];
        NSInteger index = self.editorClockWeight <= UIFontWeightThin ? 0 : (self.editorClockWeight >= UIFontWeightBold ? 2 : 1);
        UIFont *chosenFont = [UIFont fontWithName:fontNames[index] size:self.editorClockSize];
        self.editorClockLabel.font = chosenFont ?: [UIFont systemFontOfSize:self.editorClockSize weight:self.editorClockWeight];
        [self.editorClockLabel setNeedsLayout];
        [self.editorClockLabel.superview setNeedsLayout];
    }
}

- (void)showWidgetNotice {
    if (!self.customizePanel) return;
    NSInteger tag = 26028;
    UIView *old = [self.customizePanel viewWithTag:tag];
    [old removeFromSuperview];
    UILabel *notice = [[UILabel alloc] initWithFrame:CGRectMake(18, CGRectGetHeight(self.customizePanel.bounds)-126, CGRectGetWidth(self.customizePanel.bounds)-36, 38)];
    notice.tag = tag;
    notice.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleWidth;
    notice.text = @"إضافة الأدوات غير متاحة في هذه النسخة";
    notice.textAlignment = NSTextAlignmentCenter;
    notice.textColor = UIColor.whiteColor;
    notice.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.94];
    notice.layer.cornerRadius = 14;
    notice.clipsToBounds = YES;
    notice.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [self.customizePanel addSubview:notice];
}

- (void)selectLockScreenMode:(UIButton *)sender {
    if (!self.customizePanel || !sender) return;
    [sender setTitle:@"Lock Screen ✓" forState:UIControlStateNormal];
    sender.backgroundColor = [UIColor colorWithWhite:1 alpha:0.30];
}

- (void)showWallpaperNotice {
    [self toggleClockOptions];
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
    [self stopLockScreenKeepAwake];
    UIView *sheet = self.customizePanel;
    self.customizePanel = nil;
    self.editorPreview = nil;
    self.editorClockLabel = nil;
    self.editorOptionsPanel = nil;
    self.lockScreenButton = nil;
    [UIView animateWithDuration:0.15 animations:^{ sheet.alpha = 0; } completion:^(BOOL finished) { [sheet removeFromSuperview]; }];
}

- (void)hideGallery {
    [self stopLockScreenKeepAwake];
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
