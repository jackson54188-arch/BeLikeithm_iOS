//
//  ViewController.m
//  Brokenithm-iOS
//
//  Created by ester on 2020/2/28.
//  Copyright © 2020 esterTion. All rights reserved.
//

#import "ViewController.h"
#import "FunctionButton.h"
#import <math.h>

@interface ViewController () {
    BOOL pendingHideStatus;
}
- (float)sliderBandTop;
- (float)sliderBandBottom;
- (float)videoHeight;
- (CGRect)videoRect;
- (CGRect)panelRect;
- (CGRect)airRect;
- (void)applyLayout;
- (void)updateRowDivider;
- (float)mirrorPanelWidth;
- (float)mirrorPanelHeight;
- (void)startAirCheat;
- (void)stopAirCheat;
- (void)airCheatTick:(NSTimer *)timer;
- (void)updateAirLight;
- (UISwitch *)makeSwitchRow:(float *)y sel:(NSString *)selName title:(NSString *)title on:(BOOL)on;
@end

#define FUNCTION_MENU_HEIGHT 480.0f
#define SETTINGS_PANEL_WIDTH 340.0f
#define SETTINGS_ROW_HEIGHT 56.0f

// The cabinet touch panel is narrower than the game picture. CHUNITHM draws
// the はい/いいえ bar on the panel itself, so its outer edges give the exact
// extent: red left edge at 16.6% of the picture width, blue right edge at
// 83.1% (measured from the live stream), i.e. the panel spans 66.5% of it.
// The bar is centred on the picture, so the strip is centred too.
#define MIRROR_PANEL_SPAN 0.665f
// Landscape keeps the portrait shape but the whole panel never takes more
// than 3/5 of the screen height.
#define MIRROR_PANEL_MAX_HEIGHT 0.6f

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    pendingHideStatus = NO;
    [NSUserDefaults.standardUserDefaults registerDefaults:@{
        @"enableAir": @YES,
        @"autoPopMenu": @YES,
        @"invertAir": @NO,
        @"videoLayout": @YES,
        @"rowMode": @1,
        @"swapRows": @NO,
        @"menuDuration": @1.0,
        @"airCheat": @NO,
        @"airLight": @YES
    }];
    funcViewOn = YES;
    openCloseEventOnce = NO;
    UIApplication.sharedApplication.idleTimerDisabled = YES;
    
    // network permission
    /*
    {
        NSURLRequest *req = [NSURLRequest requestWithURL:[NSURL URLWithString:@"http://captive.apple.com/"]];
        [NSURLConnection sendAsynchronousRequest:req
                                           queue:[NSOperationQueue mainQueue]
                               completionHandler:^(NSURLResponse *resp, NSData *data, NSError *error) {}];
    }
     */
    
    // io view
    CGRect screenSize = [UIScreen mainScreen].bounds;
    screenWidth = screenSize.size.width;
    screenHeight = screenSize.size.height;
    float sliderHeight = screenHeight;
    videoLayout = [NSUserDefaults.standardUserDefaults boolForKey:@"videoLayout"];

    // The mirrored game picture sits above the touch panel; it stays black
    // until the PC sends the first frame. The touch field always stays below it.
    videoView = [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, screenWidth, [self videoHeight])];
    videoView.backgroundColor = [UIColor blackColor];
    videoView.contentMode = UIViewContentModeScaleAspectFit;
    videoView.clipsToBounds = YES;
    videoView.userInteractionEnabled = NO;
    [self.view addSubview:videoView];

    self.airIOView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, screenWidth, screenHeight*0.4)];
    self.sliderIOView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, screenWidth, sliderHeight)];
    self.airIOView.backgroundColor = [UIColor blackColor];
    self.airIOView.layer.borderWidth = 1.0f;
    self.airIOView.layer.borderColor = [UIColor whiteColor].CGColor;
    self.sliderIOView.layer.borderWidth = 1.0f;
    self.sliderIOView.layer.borderColor = [UIColor whiteColor].CGColor;
    [self.view addSubview:self.sliderIOView];
    [self.view addSubview:self.airIOView];
    
    // connect status view
    connectStatusView = [[UILabel alloc] initWithFrame:CGRectMake(screenWidth - 200.0, screenHeight * 0.1, 200.0, 50.0)];
    connectStatusView.userInteractionEnabled = false;
    connectStatusView.text = [[NSBundle mainBundle] localizedStringForKey:@"Not connected" value:@"" table:nil]
    ;
    connectStatusView.textAlignment = NSTextAlignmentCenter;
    connectStatusView.textColor = [UIColor whiteColor];
    connectStatusView.numberOfLines = 1;
    connectStatusView.backgroundColor = [UIColor blackColor];
    connectStatusView.layer.borderColor = [UIColor whiteColor].CGColor;
    connectStatusView.layer.borderWidth = 1.0;
    [self.view addSubview:connectStatusView];
    
    // function button view
    {
        functionBtnView = [[UIView alloc] initWithFrame:CGRectMake(0, screenHeight*0.1, 250, FUNCTION_MENU_HEIGHT)];
        [self.view addSubview:functionBtnView];
        // open/close btn
        UIView *openCloseBtnBorder;
        openCloseBtnBorder = [[UIView alloc] initWithFrame:CGRectMake(195, 0, 55, 50)];
        openCloseBtnBorder.backgroundColor = [UIColor blackColor];
        openCloseBtnBorder.layer.borderColor = [UIColor whiteColor].CGColor;
        openCloseBtnBorder.layer.borderWidth = 1.0;
        openCloseBtnBorder.layer.cornerRadius = 5;
        [functionBtnView addSubview:openCloseBtnBorder];
        openCloseBtn = [[UILabel alloc] initWithFrame:CGRectMake(5, 0, 50, 50)];
        openCloseBtn.textColor = [UIColor whiteColor];
        openCloseBtn.textAlignment = NSTextAlignmentCenter;
        openCloseBtn.text = @"◀";
        openCloseBtn.font = [UIFont systemFontOfSize:30];
        UITapGestureRecognizer *openCloseTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeFunc)];
        openCloseHold = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(openOrCloseFunc)];
        openCloseHold.minimumPressDuration = 1;
        [openCloseBtnBorder addGestureRecognizer:openCloseTap];
        [openCloseBtnBorder addGestureRecognizer:openCloseHold];
        [openCloseBtnBorder addSubview:openCloseBtn];
        // functions
        {
            NSArray<NSArray<NSString*>*> *functions = @[
                @[@"test", @"TEST"],
                @[@"service", @"SERVICE"],
                @[@"coin", [[NSBundle mainBundle] localizedStringForKey:@"Insert Coin" value:@"" table:nil]],
                @[@"card", [[NSBundle mainBundle] localizedStringForKey:@"Read Card" value:@"" table:nil]]
            ];
            float offset = 0;
            for (NSArray<NSString*> *item in functions) {
                FunctionButton *btn = [[FunctionButton alloc] initAtY:offset];
                btn.name = item[0];
                btn.text = item[1];
                [functionBtnView addSubview:btn];
                offset += 60;
            }
            UIView *enableAir;
            UILabel *enableAirLabel;
            enableAir = [[UIView alloc] initWithFrame:CGRectMake(0, offset, 200, 60)];
            enableAir.backgroundColor = [UIColor blackColor];
            enableAir.layer.borderColor = [UIColor whiteColor].CGColor;
            enableAir.layer.borderWidth = 1.0;
            [functionBtnView addSubview:enableAir];
            enableAirLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 130, 60)];
            enableAirLabel.textAlignment = NSTextAlignmentRight;
            enableAirLabel.textColor = [UIColor whiteColor];
            enableAirLabel.numberOfLines = 1;
            enableAirLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Enable Air Input" value:@"" table:nil];
            [enableAir addSubview:enableAirLabel];
            enableAirToggle = [[UISwitch alloc] initWithFrame:CGRectMake(135, 13, 50, 27)];
            [enableAir addSubview:enableAirToggle];
            offset += 60;
            
            UIView *mirrorScreen;
            UILabel *mirrorScreenLabel;
            mirrorScreen = [[UIView alloc] initWithFrame:CGRectMake(0, offset, 200, 60)];
            mirrorScreen.backgroundColor = [UIColor blackColor];
            mirrorScreen.layer.borderColor = [UIColor whiteColor].CGColor;
            mirrorScreen.layer.borderWidth = 1.0;
            [functionBtnView addSubview:mirrorScreen];
            mirrorScreenLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 130, 60)];
            mirrorScreenLabel.textAlignment = NSTextAlignmentRight;
            mirrorScreenLabel.textColor = [UIColor whiteColor];
            mirrorScreenLabel.numberOfLines = 1;
            mirrorScreenLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Mirror screen" value:@"" table:nil];
            [mirrorScreen addSubview:mirrorScreenLabel];
            mirrorScreenToggle = [[UISwitch alloc] initWithFrame:CGRectMake(135, 13, 50, 27)];
            [mirrorScreen addSubview:mirrorScreenToggle];
            offset += 60;

            UIView *airCheatRow;
            UILabel *airCheatLabel;
            airCheatRow = [[UIView alloc] initWithFrame:CGRectMake(0, offset, 200, 60)];
            airCheatRow.backgroundColor = [UIColor blackColor];
            airCheatRow.layer.borderColor = [UIColor whiteColor].CGColor;
            airCheatRow.layer.borderWidth = 1.0;
            [functionBtnView addSubview:airCheatRow];
            airCheatLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 130, 60)];
            airCheatLabel.textAlignment = NSTextAlignmentRight;
            airCheatLabel.textColor = [UIColor whiteColor];
            airCheatLabel.numberOfLines = 1;
            airCheatLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Air Cheat" value:@"Air Cheat" table:nil];
            [airCheatRow addSubview:airCheatLabel];
            airCheatToggle = [[UISwitch alloc] initWithFrame:CGRectMake(135, 13, 50, 27)];
            [airCheatRow addSubview:airCheatToggle];
            offset += 60;

            FunctionButton *moreBtn = [[FunctionButton alloc] initAtY:offset];
            offset += 60;
            moreBtn.name = @"more_setting_button";
            moreBtn.text = [[NSBundle mainBundle] localizedStringForKey:@"Settings" value:@"More..." table:nil];
            moreBtn.userInteractionEnabled = YES;
            UITapGestureRecognizer *moreBtnTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(openSettings)];
            [moreBtn addGestureRecognizer:moreBtnTap];
            [functionBtnView addSubview:moreBtn];
            
            [self loadPrefs];
            [enableAirToggle addTarget:self action:@selector(enableAirChanged) forControlEvents:UIControlEventValueChanged];
            [mirrorScreenToggle addTarget:self action:@selector(mirrorScreenChanged) forControlEvents:UIControlEventValueChanged];
            [airCheatToggle addTarget:self action:@selector(airCheatChanged) forControlEvents:UIControlEventValueChanged];
        }
    }

    // In-app settings panel (replaces the jump to iOS Settings.app)
    {
        settingsView = [[UIView alloc] initWithFrame:CGRectZero];
        settingsView.backgroundColor = [UIColor colorWithWhite:0 alpha:0.92];
        settingsView.layer.borderColor = [UIColor whiteColor].CGColor;
        settingsView.layer.borderWidth = 1.0;
        settingsView.hidden = YES;
        [self.view addSubview:settingsView];

        settingsScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
        [settingsView addSubview:settingsScroll];

        UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 8, 240, 40)];
        titleLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Settings" value:@"Settings" table:nil];
        titleLabel.textColor = [UIColor whiteColor];
        titleLabel.font = [UIFont boldSystemFontOfSize:20];
        [settingsScroll addSubview:titleLabel];

        UIView *closeBorder = [[UIView alloc] initWithFrame:CGRectMake(280, 8, 50, 40)];
        closeBorder.backgroundColor = [UIColor blackColor];
        closeBorder.layer.borderColor = [UIColor whiteColor].CGColor;
        closeBorder.layer.borderWidth = 1.0;
        closeBorder.layer.cornerRadius = 5;
        UILabel *closeLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 50, 40)];
        closeLabel.text = @"✕";
        closeLabel.textColor = [UIColor whiteColor];
        closeLabel.textAlignment = NSTextAlignmentCenter;
        closeLabel.font = [UIFont systemFontOfSize:22];
        [closeBorder addSubview:closeLabel];
        UITapGestureRecognizer *closeTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closeSettings)];
        [closeBorder addGestureRecognizer:closeTap];
        [settingsScroll addSubview:closeBorder];

        float y = 56;
        autoPopToggle = [self makeSwitchRow:&y sel:@"autoPopChanged" title:@"Auto Pop Menu" on:autoPopMenu];
        invertAirToggle = [self makeSwitchRow:&y sel:@"invertAirChanged" title:@"Invert Air Input Layout" on:invertAir];
        swapRowsToggle = [self makeSwitchRow:&y sel:@"swapRowsChanged" title:@"Swap sensor rows" on:swapRows];
        airLightToggle = [self makeSwitchRow:&y sel:@"airLightChanged" title:@"Air Touch Light" on:airLight];

        // Touch row mode (segmented)
        UIView *rowModeRow = [[UIView alloc] initWithFrame:CGRectMake(0, y, SETTINGS_PANEL_WIDTH - 16, SETTINGS_ROW_HEIGHT)];
        rowModeRow.backgroundColor = [UIColor clearColor];
        [settingsScroll addSubview:rowModeRow];
        UILabel *rowModeLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 0, 120, SETTINGS_ROW_HEIGHT)];
        rowModeLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Touch row mode" value:@"Touch row mode" table:nil];
        rowModeLabel.textColor = [UIColor whiteColor];
        rowModeLabel.font = [UIFont systemFontOfSize:13];
        rowModeLabel.numberOfLines = 2;
        [rowModeRow addSubview:rowModeLabel];
        rowModeSeg = [[UISegmentedControl alloc] initWithItems:@[
            [[NSBundle mainBundle] localizedStringForKey:@"16 zones (original)" value:@"16" table:nil],
            [[NSBundle mainBundle] localizedStringForKey:@"32 zones (independent rows)" value:@"32" table:nil],
            [[NSBundle mainBundle] localizedStringForKey:@"32 zones (upper row + primary)" value:@"32+" table:nil]
        ]];
        rowModeSeg.frame = CGRectMake(128, 10, SETTINGS_PANEL_WIDTH - 144, 36);
        rowModeSeg.selectedSegmentIndex = rowMode;
        [rowModeSeg addTarget:self action:@selector(rowModeChanged) forControlEvents:UIControlEventValueChanged];
        [rowModeRow addSubview:rowModeSeg];
        y += SETTINGS_ROW_HEIGHT;

        // Hold duration slider
        UIView *durationRow = [[UIView alloc] initWithFrame:CGRectMake(0, y, SETTINGS_PANEL_WIDTH - 16, SETTINGS_ROW_HEIGHT)];
        durationRow.backgroundColor = [UIColor clearColor];
        [settingsScroll addSubview:durationRow];
        UILabel *durationLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 0, 100, SETTINGS_ROW_HEIGHT)];
        durationLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Hold duration" value:@"Hold duration" table:nil];
        durationLabel.textColor = [UIColor whiteColor];
        durationLabel.font = [UIFont systemFontOfSize:13];
        durationLabel.numberOfLines = 2;
        [durationRow addSubview:durationLabel];
        menuDurationSlider = [[UISlider alloc] initWithFrame:CGRectMake(112, 14, SETTINGS_PANEL_WIDTH - 128, 28)];
        menuDurationSlider.minimumValue = 0.5;
        menuDurationSlider.maximumValue = 2.0;
        menuDurationSlider.value = [menuHoldDuration floatValue];
        [menuDurationSlider addTarget:self action:@selector(menuDurationChanged) forControlEvents:UIControlEventValueChanged];
        [durationRow addSubview:menuDurationSlider];
        y += SETTINGS_ROW_HEIGHT;

        settingsScroll.contentSize = CGSizeMake(SETTINGS_PANEL_WIDTH - 16, y + 12);
    }
    
    // led gradient layer
    ledBackground = [CAGradientLayer layer];
    ledBackground.frame = CGRectMake(0, 0, screenWidth, sliderHeight);
    [self.sliderIOView.layer addSublayer:ledBackground];
    ledBackground.startPoint = CGPointMake(1,0);
    ledBackground.endPoint = CGPointMake(0,0);
    ledBackground.actions = [NSDictionary dictionaryWithObject:[NSNull null] forKey:@"colors"];
    {
        float pointOffset = 0;
        float gapSmall = 1.0/16/8, gapBig = 1.0/16*6/8;
        NSMutableArray *locations = [NSMutableArray arrayWithCapacity:49];
        for (int i=0,off=-1; i<16; i++) {
            locations[++off] = [NSNumber numberWithFloat:pointOffset];
            pointOffset += gapSmall;
            locations[++off] = [NSNumber numberWithFloat:pointOffset];
            pointOffset += gapBig;
            locations[++off] = [NSNumber numberWithFloat:pointOffset];
            pointOffset += gapSmall;
        }
        locations[48] = @1;
        ledBackground.locations = locations;
    }
    
    struct CGColor *gridBorderColor = [UIColor colorWithWhite:1.0 alpha:0.2].CGColor;
    airBands = [NSMutableArray arrayWithCapacity:6];
    for (int i=0;i<6;i++) {
        UIView *airInput = [[UIView alloc] initWithFrame:CGRectZero];
        airInput.layer.borderWidth = 1.0f;
        airInput.layer.borderColor = gridBorderColor;
        [self.airIOView addSubview:airInput];
        [airBands addObject:airInput];
    }
    
    sliderColumns = [NSMutableArray arrayWithCapacity:16];
    for (int i=0;i<16;i++) {
        UIView *sliderInput = [[UIView alloc] initWithFrame:CGRectZero];
        sliderInput.layer.borderWidth = 1.0f;
        sliderInput.layer.borderColor = gridBorderColor;
        [self.sliderIOView addSubview:sliderInput];
        [sliderColumns addObject:sliderInput];
    }

    rowDividerView = [[UIView alloc] initWithFrame:CGRectMake(0, screenHeight / 2 - 0.5, screenWidth, 1)];
    rowDividerView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    rowDividerView.userInteractionEnabled = NO;
    [self.sliderIOView addSubview:rowDividerView];

    rowTopLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    rowTopLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Upper row" value:@"Upper row" table:nil];
    rowTopLabel.textAlignment = NSTextAlignmentRight;
    rowTopLabel.font = [UIFont systemFontOfSize:12];
    rowTopLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    rowTopLabel.userInteractionEnabled = NO;
    [self.sliderIOView addSubview:rowTopLabel];

    rowBottomLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    rowBottomLabel.text = [[NSBundle mainBundle] localizedStringForKey:@"Lower row" value:@"Lower row" table:nil];
    rowBottomLabel.textAlignment = NSTextAlignmentRight;
    rowBottomLabel.font = [UIFont systemFontOfSize:12];
    rowBottomLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    rowBottomLabel.userInteractionEnabled = NO;
    [self.sliderIOView addSubview:rowBottomLabel];

    [self applyLayout];

    server = [[SocketDelegate alloc] init];
    server.parentVc = self;
    NSLog(@"server created");
}

-(void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGSize size = self.view.bounds.size;
    if (size.width < 1 || size.height < 1) return;
    if (!connectStatusView || !functionBtnView) return;
    if (fabs(size.width - screenWidth) < 0.5 && fabs(size.height - screenHeight) < 0.5) return;

    // Portrait gives the panel far more height: the 16:9 picture stays at the
    // top and everything below it becomes touch surface.
    BOOL statusVisible = connectStatusView.frame.origin.x < screenWidth - 1;
    screenWidth = size.width;
    screenHeight = size.height;

    connectStatusView.frame = CGRectMake(statusVisible ? screenWidth - 200.0 : screenWidth,
                                         screenHeight * 0.1, 200.0, 50.0);
    functionBtnView.frame = CGRectMake(funcViewOn ? 0 : -200, screenHeight * 0.1,
                                       250, FUNCTION_MENU_HEIGHT);
    [self applyLayout];
}

-(void)loadPrefs {
    // enable air
    BOOL pref = [NSUserDefaults.standardUserDefaults boolForKey:@"enableAir"];
    [enableAirToggle setOn:pref animated:NO];
    [self updateAirEnabled:pref];
    
    // auto pop
    autoPopMenu = [NSUserDefaults.standardUserDefaults boolForKey:@"autoPopMenu"];
    
    // invert air
    pref = [NSUserDefaults.standardUserDefaults boolForKey:@"invertAir"];
    [self updateAirInverted:pref];

    // mirror: game picture on top, touch panel laid out to match
    BOOL videoPref = [NSUserDefaults.standardUserDefaults boolForKey:@"videoLayout"];
    videoLayout = videoPref;
    [mirrorScreenToggle setOn:videoLayout animated:NO];
    [self applyLayout];

    // touch rows: 0 = 16 zones, 1 = independent 32, 2 = upper row also sends primary
    rowMode = (int)[NSUserDefaults.standardUserDefaults integerForKey:@"rowMode"];
    if (rowMode < 0 || rowMode > 2) rowMode = 1;
    swapRows = [NSUserDefaults.standardUserDefaults boolForKey:@"swapRows"];
    [self updateRowDivider];

    // hold duration
    menuHoldDuration = [NSUserDefaults.standardUserDefaults valueForKey:@"menuDuration"];
    openCloseHold.minimumPressDuration = [menuHoldDuration floatValue];

    // air cheat + local lighting
    airCheat = [NSUserDefaults.standardUserDefaults boolForKey:@"airCheat"];
    airLight = [NSUserDefaults.standardUserDefaults boolForKey:@"airLight"];

    // in-app settings toggles
    [autoPopToggle setOn:autoPopMenu animated:NO];
    [invertAirToggle setOn:invertAir animated:NO];
    [swapRowsToggle setOn:swapRows animated:NO];
    [airLightToggle setOn:airLight animated:NO];
    rowModeSeg.selectedSegmentIndex = rowMode;
    menuDurationSlider.value = [menuHoldDuration floatValue];
    [airCheatToggle setOn:airCheat animated:NO];

    if (airCheat) [self startAirCheat]; else [self stopAirCheat];
    [self updateAirLight];
}

-(UISwitch *)makeSwitchRow:(float *)y sel:(NSString *)selName title:(NSString *)title on:(BOOL)on {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, *y, SETTINGS_PANEL_WIDTH - 16, SETTINGS_ROW_HEIGHT)];
    row.backgroundColor = [UIColor clearColor];
    [settingsScroll addSubview:row];
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(8, 0, 230, SETTINGS_ROW_HEIGHT)];
    label.text = [[NSBundle mainBundle] localizedStringForKey:title value:title table:nil];
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont systemFontOfSize:14];
    label.numberOfLines = 2;
    [row addSubview:label];
    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(SETTINGS_PANEL_WIDTH - 92, 14, 50, 27)];
    [sw setOn:on animated:NO];
    [sw addTarget:self action:NSSelectorFromString(selName) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];
    *y += SETTINGS_ROW_HEIGHT;
    return sw;
}

-(void)updateLed:(NSData*)rgbData {
    if (rgbData.length != 32*3) return;
    NSMutableArray *colorArr = [NSMutableArray arrayWithCapacity:33];
    colorArr[0] = (__bridge id)([UIColor colorWithWhite:0 alpha:0].CGColor);
    uint8_t *rgb = (uint8_t*)rgbData.bytes;
    for (int i=0, off=0; i<32; i++) {
        float r = rgb[i*3+1], g = rgb[i*3+2], b = rgb[i*3];
        r /= 255.0;
        g /= 255.0;
        b /= 255.0;
        UIColor *color = [UIColor colorWithRed:r green:g blue:b alpha:1];
        colorArr[++off] = (__bridge id)color.CGColor;
        off += (i+1)&1;
        colorArr[off] = (__bridge id)color.CGColor;
    }
    ledBackground.colors = colorArr;
    [ledBackground setNeedsDisplay];
}
-(void)updateVideo:(NSData*)jpegData {
    if (!videoLayout || jpegData.length == 0) return;
    UIImage *image = [UIImage imageWithData:jpegData];
    if (image) videoView.image = image;
}
-(void)mirrorScreenChanged {
    BOOL pref = mirrorScreenToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:pref forKey:@"videoLayout"];
    videoLayout = pref;
    [self applyLayout];
}
-(void)enableAirChanged{
    BOOL pref = enableAirToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:pref forKey:@"enableAir"];
    [self updateAirEnabled:pref];
    
    uint8_t airConf[] = {4, 'A', 'I', 'R', pref};
    NSData *airConfData = [NSData dataWithBytes:airConf length:sizeof(airConf)];
    [server BroadcastData:airConfData];
}
-(void)updateAirEnabled:(BOOL)enable {
    self.airIOView.hidden = !enable;
    airEnabled = enable;
    [self applyLayout];
}

-(void)updateAirInverted:(BOOL)invert {
    invertAir = invert;
    [self applyLayout];
}

-(float)videoHeight {
    // The game picture keeps its 16:9 shape.
    float height = screenWidth * 9.0f / 16.0f;
    return height < screenHeight ? height : screenHeight;
}

-(float)mirrorPanelWidth {
    return screenWidth * MIRROR_PANEL_SPAN;
}

-(float)mirrorPanelHeight {
    float height = [self mirrorPanelWidth] * 9.0f / 21.0f;
    float limit = screenHeight * MIRROR_PANEL_MAX_HEIGHT;
    return height < limit ? height : limit;
}

-(CGRect)videoRect {
    if (!videoLayout) return CGRectZero;
    float video = [self videoHeight];
    // Portrait stacks a 21:9 panel under the picture; center the pair.
    float panel = 0;
    if (screenHeight > screenWidth) {
        panel = [self mirrorPanelHeight];
        if (video + panel > screenHeight) panel = screenHeight - video;
    }
    float top = (screenHeight - video - panel) / 2.0f;
    if (top < 0) top = 0;
    return CGRectMake(0, top, screenWidth, video);
}

-(CGRect)panelRect {
    if (videoLayout) {
        float width = [self mirrorPanelWidth];
        float height = [self mirrorPanelHeight];
        if (screenWidth > screenHeight) {
            // Landscape: same shape as portrait, stuck to the bottom edge of
            // the screen and laid over the lower part of the picture.
            return CGRectMake((screenWidth - width) / 2.0f, screenHeight - height,
                              width, height);
        }
        // Portrait: a 21:9 strip whose edges line up with the game's touch bar.
        CGRect video = [self videoRect];
        float room = screenHeight - CGRectGetMaxY(video);
        if (height > room) height = room;
        if (height < 1) height = 1;
        return CGRectMake((screenWidth - width) / 2.0f, CGRectGetMaxY(video),
                          width, height);
    }
    float top = [self sliderBandTop];
    return CGRectMake(0, top, screenWidth, [self sliderBandBottom] - top);
}

-(CGRect)airRect {
    if (videoLayout && screenWidth > screenHeight) {
        // Landscape: the air third is the top part of the bottom touch panel.
        CGRect panel = [self panelRect];
        return CGRectMake(panel.origin.x, panel.origin.y,
                          panel.size.width, panel.size.height / 3.0f);
    }
    float airHeight = screenHeight * 0.4f;
    if (videoLayout) {
        CGRect video = [self videoRect];
        if (airHeight > video.size.height) airHeight = video.size.height;
        return CGRectMake(0, video.origin.y + (invertAir ? video.size.height - airHeight : 0),
                          screenWidth, airHeight);
    }
    return CGRectMake(0, invertAir ? screenHeight - airHeight : 0, screenWidth, airHeight);
}

-(void)applyLayout {
    CGRect video = [self videoRect];
    videoView.frame = video;
    videoView.hidden = !videoLayout;

    // In mirror layout the air zones sit on the picture itself; a clear
    // background keeps the game visible behind the grid.
    CGRect air = [self airRect];
    self.airIOView.frame = air;
    self.airIOView.backgroundColor = videoLayout ? [UIColor clearColor] : [UIColor blackColor];
    self.airIOView.layer.borderWidth = videoLayout ? 0.0f : 1.0f;
    self.airIOView.layer.borderColor = (videoLayout
        ? [UIColor colorWithWhite:1.0 alpha:0.25]
        : [UIColor whiteColor]).CGColor;
    float bandHeight = air.size.height / 6.0f;
    for (NSUInteger i = 0; i < airBands.count; i++) {
        UIView *band = airBands[i];
        band.frame = CGRectMake(0, i * bandHeight, air.size.width, bandHeight);
    }

    CGRect panel = [self panelRect];
    self.sliderIOView.frame = panel;
    float columnWidth = panel.size.width / 16.0f;
    for (NSUInteger i = 0; i < sliderColumns.count; i++) {
        UIView *column = sliderColumns[i];
        column.frame = CGRectMake(i * columnWidth, 0, columnWidth, panel.size.height);
    }
    ledBackground.frame = CGRectMake(0, 0, panel.size.width, panel.size.height);
    // In landscape the panel lies on the picture, so the LED colours would
    // hide the game; keep them only on the separate portrait panel.
    ledBackground.opacity = (videoLayout && screenWidth > screenHeight) ? 0.0f : 1.0f;
    [self updateRowDivider];
    [self updateAirLight];

    if (settingsView) {
        float h = screenHeight * 0.8f;
        if (h > 620) h = 620;
        settingsView.frame = CGRectMake(0, screenHeight * 0.1f, SETTINGS_PANEL_WIDTH, h);
        settingsScroll.frame = settingsView.bounds;
    }
}

// Normal (non-mirror) layout: the playable band excludes the air strip.
-(float)sliderBandTop {
    if (!airEnabled) return 0;
    return invertAir ? 0 : screenHeight * 0.4;
}
-(float)sliderBandBottom {
    if (!airEnabled) return screenHeight;
    return invertAir ? screenHeight * 0.6 : screenHeight;
}
-(void)updateRowDivider {
    rowDividerView.hidden = (rowMode == 0);
    rowTopLabel.hidden = (rowMode == 0);
    rowBottomLabel.hidden = (rowMode == 0);
    // Row labels live inside the slider view, so measure in its own space.
    float bandWidth = self.sliderIOView.frame.size.width;
    float bandHeight = self.sliderIOView.frame.size.height;
    // Landscape with air splits the panel into three equal sections: lower
    // row, upper row and air. Without air it falls back to two halves.
    BOOL triSplit = videoLayout && screenWidth > screenHeight && airEnabled;
    float top = triSplit ? bandHeight / 3.0f : 0;
    float split = bandHeight - (bandHeight - top) / 2.0f;
    rowDividerView.frame = CGRectMake(0, split - 0.5, bandWidth, 1);
    rowTopLabel.frame = CGRectMake(bandWidth - 190, (top + split) / 2.0f - 10, 180, 20);
    rowBottomLabel.frame = CGRectMake(bandWidth - 190, (split + bandHeight) / 2.0f - 10, 180, 20);
}

-(void)openOrCloseFunc {
    if (self->touchCount > 1) return;
    if (funcViewOn) {
        [self closeFunc];
    } else {
        [self openFunc];
    }
}
-(void)closeFunc {
    if (!openCloseEventOnce && funcViewOn) {
        funcViewOn = NO;
        openCloseEventOnce = YES;
        [UIView animateWithDuration:0.3 animations:^{
            self->functionBtnView.frame = CGRectMake(-200, self->screenHeight*0.1, 250, FUNCTION_MENU_HEIGHT);
        }];
        openCloseBtn.text = @"▶";
        struct ioBuf buf = {0};
        [self sendIoBuf:&buf];
    }
}
-(void)openFunc {
    if (!openCloseEventOnce && !funcViewOn) {
        funcViewOn = YES;
        openCloseEventOnce = YES;
        [UIView animateWithDuration:0.3 animations:^{
            self->functionBtnView.frame = CGRectMake(0, self->screenHeight*0.1, 250, FUNCTION_MENU_HEIGHT);
        }];
        openCloseBtn.text = @"◀";
        struct ioBuf buf = {0};
        [self sendIoBuf:&buf];
    }
}
-(void)openSettings {
    settingsView.hidden = NO;
    [self.view bringSubviewToFront:settingsView];
}
-(void)closeSettings {
    settingsView.hidden = YES;
}
-(void)autoPopChanged {
    autoPopMenu = autoPopToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:autoPopMenu forKey:@"autoPopMenu"];
}
-(void)invertAirChanged {
    invertAir = invertAirToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:invertAir forKey:@"invertAir"];
    [self updateAirInverted:invertAir];
}
-(void)swapRowsChanged {
    swapRows = swapRowsToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:swapRows forKey:@"swapRows"];
}
-(void)rowModeChanged {
    rowMode = (int)rowModeSeg.selectedSegmentIndex;
    [NSUserDefaults.standardUserDefaults setInteger:rowMode forKey:@"rowMode"];
    [self updateRowDivider];
}
-(void)menuDurationChanged {
    menuHoldDuration = @(menuDurationSlider.value);
    [NSUserDefaults.standardUserDefaults setFloat:menuDurationSlider.value forKey:@"menuDuration"];
    openCloseHold.minimumPressDuration = menuDurationSlider.value;
}
-(void)airLightChanged {
    airLight = airLightToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:airLight forKey:@"airLight"];
    [self updateAirLight];
}
-(void)airCheatChanged {
    airCheat = airCheatToggle.on;
    [NSUserDefaults.standardUserDefaults setBool:airCheat forKey:@"airCheat"];
    if (airCheat) [self startAirCheat]; else [self stopAirCheat];
    [self updateAirLight];
}
-(void)startAirCheat {
    [self stopAirCheat];
    airCheatPhase = 0;
    airCheatTimer = [NSTimer scheduledTimerWithTimeInterval:2.0/11.0 target:self
                                                   selector:@selector(airCheatTick:)
                                                   userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:airCheatTimer forMode:UITrackingRunLoopMode];
}
-(void)stopAirCheat {
    if (airCheatTimer) {
        [airCheatTimer invalidate];
        airCheatTimer = nil;
    }
}
-(void)airCheatTick:(NSTimer *)timer {
    if (!airCheat) { [self stopAirCheat]; return; }
    int p = airCheatPhase % 11;
    int idx = (p <= 5) ? p : (10 - p);
    airCheatPhase++;
    if (airCheatPhase > 1000000) airCheatPhase = 0;

    uint8_t airIdx[] = {4,5,2,3,0,1};
    struct ioBuf buf = {0};
    buf.air[airIdx[idx]] = 1;
    [self sendIoBuf:&buf];
    [self updateAirLight];
}
-(void)updateAirLight {
    if (!airBands) return;
    if (!airLight) {
        for (UIView *band in airBands) band.backgroundColor = [UIColor clearColor];
        return;
    }
    if (!airCheat) {
        for (UIView *band in airBands) band.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
        return;
    }
    int p = ((airCheatPhase - 1) % 11 + 11) % 11;
    int current = (p <= 5) ? p : (10 - p);
    for (int i = 0; i < airBands.count; i++) {
        float d = fabsf((float)i - (float)current);
        float intensity = 1.0f - d / 3.0f;
        if (intensity < 0) intensity = 0;
        UIColor *c = [UIColor colorWithRed:0.20f*intensity green:0.75f*intensity
                                      blue:1.0f*intensity alpha:0.15f + 0.55f*intensity];
        ((UIView *)airBands[i]).backgroundColor = c;
    }
}

-(BOOL)prefersStatusBarHidden { return YES; }
-(UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return UIRectEdgeAll; }
-(BOOL)prefersHomeIndicatorAutoHidden { return YES; }
-(UIStatusBarStyle) preferredStatusBarStyle { return UIStatusBarStyleLightContent; }
-(UIEditingInteractionConfiguration)editingInteractionConfiguration { return UIEditingInteractionConfigurationNone; }

-(void)sendIoBuf:(struct ioBuf*)buf {
    buf->len = sizeof(*buf) - 1;
    buf->head[0] = 'I';
    buf->head[1] = 'N';
    buf->head[2] = 'P';
    // 作弊慢下来后，触摸/菜单发出的 INP 包不能把当前 air 位清成 0。
    // 统一在这里补上当前正在触发的那一路，保证游戏始终看得到稳定的 air 状态。
    if (airCheat) {
        uint8_t airIdx[] = {4,5,2,3,0,1};
        int p = ((airCheatPhase - 1) % 11 + 11) % 11;
        int idx = (p <= 5) ? p : (10 - p);
        buf->air[airIdx[idx]] = 1;
    }
    NSData* io = [NSData dataWithBytes:buf length:sizeof(*buf)];
    [server BroadcastData:io];
}
-(void)updateTouches:(UIEvent *)event {
    self->touchCount = event.allTouches.count;
    if (openCloseEventOnce) {
        if (event.allTouches.count == 1 && [event.allTouches anyObject].phase == UITouchPhaseEnded) {
            openCloseEventOnce = NO;
        }
        return;
    }
    CGRect air = [self airRect];
    float airIOHeight = air.size.height / 6;
    CGRect panel = [self panelRect];
    float sliderIOWidth = panel.size.width / 16;
    float panelLeft = panel.origin.x;
    float panelRight = CGRectGetMaxX(panel);
    float panelTop = panel.origin.y;
    float panelBottom = CGRectGetMaxY(panel);
    struct ioBuf buf = {0};
    for (UITouch *touch in event.allTouches) {
        UITouchPhase phase = touch.phase;
        if (phase == UITouchPhaseBegan || phase == UITouchPhaseMoved || phase == UITouchPhaseStationary) {
            if (funcViewOn) {
                CGPoint funcPoint = [touch locationInView:functionBtnView];
                if (funcPoint.x > 0 && funcPoint.x < 200 &&
                    funcPoint.y > 0 && funcPoint.y < FUNCTION_MENU_HEIGHT) {
                    if (funcPoint.y < 60) {
                        buf.testBtn = 1;
                    } else if (funcPoint.y < 120) {
                        buf.serviceBtn = 1;
                    } else if (funcPoint.y < 180) {
                        if (phase == UITouchPhaseBegan) {
                            uint8_t btnPress[] = {4, 'F', 'N', 'C', BNI_FUNCTION_COIN};
                            NSData *btnPressData = [NSData dataWithBytes:btnPress length:sizeof(btnPress)];
                            [server BroadcastData:btnPressData];
                        }
                    } else if (funcPoint.y < 240) {
                        if (phase == UITouchPhaseBegan) {
                            uint8_t btnPress[] = {4, 'F', 'N', 'C', BNI_FUNCTION_CARD};
                            NSData *btnPressData = [NSData dataWithBytes:btnPress length:sizeof(btnPress)];
                            [server BroadcastData:btnPressData];
                        }
                    }
                    continue;
                }
            }
            CGPoint point = [touch locationInView:nil];
            float pointX = screenWidth - point.x, pointY = point.y;
            BOOL inAirRange = airEnabled && pointY >= air.origin.y
                              && pointY < CGRectGetMaxY(air);
            if (videoLayout && screenWidth > screenHeight) {
                // The landscape air strip is inset with the panel.
                inAirRange = inAirRange && point.x >= air.origin.x
                             && point.x < CGRectGetMaxX(air);
            }
            if (inAirRange && !airCheat) {
                int idx;
                if (invertAir) {
                    idx = (CGRectGetMaxY(air) - pointY) / airIOHeight;
                } else {
                    idx = (pointY - air.origin.y) / airIOHeight;
                }
                if (idx < 0) idx = 0;
                if (idx > 5) idx = 5;
                uint8_t airIdx[] = {4,5,2,3,0,1};
                buf.air[airIdx[idx]] = 1;
            } else {
                // Streaming layout: only presses inside the panel band count;
                // in portrait the strip is inset to the game's touch bar.
                if (point.x < panelLeft || point.x >= panelRight) continue;
                if (pointY < panelTop || pointY >= panelBottom) continue;
                float pointPos = (pointX - panelLeft) / sliderIOWidth;
                int idx = (int)pointPos;
                if (idx < 0) idx = 0;
                if (idx > 15) idx = 15;

                // The cabinet panel has two sensor rows per column: the lower row
                // carries slides and taps (2k), the upper row the second-layer
                // hold/tap (2k+1). rowMode 0 keeps the original 16-lane behaviour.
                BOOL upper = NO;
                if (rowMode != 0) {
                    float bandMid;
                    if (videoLayout && screenWidth > screenHeight && airEnabled) {
                        // Landscape: the air third sits above the two touch rows.
                        bandMid = panelTop + panel.size.height * 2.0f / 3.0f;
                    } else {
                        bandMid = (panelTop + panelBottom) / 2;
                    }
                    upper = (pointY < bandMid);
                }
                int row = upper ? 1 : 0;
                if (rowMode != 0 && swapRows) row = 1 - row;
                int primaryRow = swapRows ? 1 : 0;
                int setIdx = idx*2 + row;
                if (buf.slider[ setIdx ] != 0) {
                    setIdx = idx*2 + (1 - row);
                }
                buf.slider[ setIdx ] = 0x80;
                if (rowMode == 2 && upper) {
                    buf.slider[ idx*2 + primaryRow ] = 0x80;
                }
                if (idx > 0) { if ((pointPos - idx) * 4 < 1) {
                    int nidx = idx - 1;
                    setIdx = nidx*2 + row;
                    if (buf.slider[ setIdx ] != 0) {
                        setIdx = nidx*2 + (1 - row);
                    }
                    buf.slider[ setIdx ] = 0x80;
                    if (rowMode == 2 && upper) {
                        buf.slider[ nidx*2 + primaryRow ] = 0x80;
                    }
                } } else if (idx < 15) { if ((pointPos - idx) * 4 > 3) {
                    int nidx = idx + 1;
                    setIdx = nidx*2 + row;
                    if (buf.slider[ setIdx ] != 0) {
                        setIdx = nidx*2 + (1 - row);
                    }
                    buf.slider[ setIdx ] = 0x80;
                    if (rowMode == 2 && upper) {
                        buf.slider[ nidx*2 + primaryRow ] = 0x80;
                    }
                } }
            }
        }
    }
    [self sendIoBuf:&buf];
}

-(void)hideStatus {
    pendingHideStatus = NO;
    [UIView animateWithDuration:0.5 animations:^{
        self->connectStatusView.frame = CGRectMake(self->screenWidth, self->screenHeight * 0.1, 200.0, 50.0);
    }];
}
-(void)connected {
    connectStatusView.text = [[NSBundle mainBundle] localizedStringForKey:@"Connected" value:@"" table:nil];
    [self performSelector:@selector(hideStatus) withObject:nil afterDelay:3];
    pendingHideStatus = YES;
    
    uint8_t airConf[] = {4, 'A', 'I', 'R', airEnabled};
    NSData *airConfData = [NSData dataWithBytes:airConf length:sizeof(airConf)];
    [server BroadcastData:airConfData];
    if (airCheat) [self startAirCheat];
}
-(void)disconnected {
    if (pendingHideStatus) {
        [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(hideStatus) object:nil];
    }
    connectStatusView.text = [[NSBundle mainBundle] localizedStringForKey:@"Not connected" value:@"" table:nil];
    [UIView animateWithDuration:0.3 animations:^{
        self->connectStatusView.frame = CGRectMake(self->screenWidth - 200.0, self->screenHeight * 0.1, 200.0, 50.0);
    }];
    [self stopAirCheat];
    if (autoPopMenu) {
        [self openFunc];
    }
}
-(void)becomeInactive {
    struct ioBuf buf = {0};
    [self sendIoBuf:&buf];
}
-(void)becomeActive {
    [self loadPrefs];
}

@end
