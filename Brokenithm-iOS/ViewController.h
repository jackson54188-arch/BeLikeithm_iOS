//
//  ViewController.h
//  Brokenithm-iOS
//
//  Created by ester on 2020/2/28.
//  Copyright © 2020 esterTion. All rights reserved.
//

#pragma once

@class SocketDelegate;
@class MainView;

#import <UIKit/UIKit.h>
#import <CocoaAsyncSocket/GCDAsyncSocket.h>
#import "SocketDelegate.h"
#import "MainApp.h"

@interface ViewController : UIViewController {
    float screenWidth;
    float screenHeight;
    SocketDelegate *server;
    UILabel *connectStatusView;
    CAGradientLayer *ledBackground;
    
    BOOL openCloseEventOnce;
    BOOL funcViewOn;
    UIView *functionBtnView;
    UILabel *openCloseBtn;
    UISwitch *enableAirToggle;
    UISwitch *mirrorScreenToggle;
    UISwitch *airCheatToggle;
    BOOL airEnabled;
    BOOL autoPopMenu;
    BOOL invertAir;
    BOOL videoLayout;
    int rowMode;
    BOOL swapRows;
    BOOL airCheat;
    BOOL airLight;
    NSTimer *airCheatTimer;
    int airCheatPhase;
    UIImageView *videoView;
    NSMutableArray *airBands;
    NSMutableArray *sliderColumns;
    UIView *rowDividerView;
    UILabel *rowTopLabel;
    UILabel *rowBottomLabel;
    NSNumber *menuHoldDuration;
    UILongPressGestureRecognizer *openCloseHold;
    int touchCount;
    UIView *settingsView;
    UIScrollView *settingsScroll;
    UISwitch *autoPopToggle;
    UISwitch *invertAirToggle;
    UISwitch *swapRowsToggle;
    UISegmentedControl *rowModeSeg;
    UISlider *menuDurationSlider;
    UISwitch *airLightToggle;
}
@property UIView *airIOView;
@property UIView *sliderIOView;

-(void)updateLed:(NSData*)rgbData;
-(void)updateVideo:(NSData*)jpegData;
-(void)updateTouches:(UIEvent *)event;
-(void)connected;
-(void)disconnected;
-(void)becomeInactive;
-(void)becomeActive;

@end

struct ioBuf {
    uint8_t len;
    char head[3];
    uint8_t air[6];
    uint8_t slider[32];
    uint8_t testBtn;
    uint8_t serviceBtn;
};

enum {
    BNI_FUNCTION_COIN = 1,
    BNI_FUNCTION_CARD
};
