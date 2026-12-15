//
//  AAChartView.m
//  AAChartKit
//
//  Created by An An on 17/1/16.
//  Copyright © 2017年 An An. All rights reserved.
//*************** ...... SOURCE CODE ...... ***************
//***...................................................***
//*** https://github.com/AAChartModel/AAChartKit        ***
//*** https://github.com/AAChartModel/AAChartKit-Swift  ***
//***...................................................***
//*************** ...... SOURCE CODE ...... ***************

/*
 
 * -------------------------------------------------------------------------------
 *
 * 🌕 🌖 🌗 🌘  ❀❀❀   WARM TIPS!!!   ❀❀❀ 🌑 🌒 🌓 🌔
 *
 * Please contact me on GitHub,if there are any problems encountered in use.
 * GitHub Issues : https://github.com/AAChartModel/AAChartKit/issues
 * ------------------------------------------------------------------------------
 * And if you want to contribute for this project, please contact me as well
 * GitHub        : https://github.com/AAChartModel
 * StackOverflow : https://stackoverflow.com/users/12302132/codeforu
 * JianShu       : https://www.jianshu.com/u/f1e6753d4254
 * SegmentFault  : https://segmentfault.com/u/huanghunbieguan
 *
 * -------------------------------------------------------------------------------
 
 */

#import "AAChartView.h"
#import "AAJsonConverter.h"

@implementation AAWeakProxy

- (instancetype)initWithTarget:(id)target {
    _target = target;
    return self;
}

+ (instancetype)proxyWithTarget:(id)target {
    return [[AAWeakProxy alloc] initWithTarget:target];
}

- (id)forwardingTargetForSelector:(SEL)selector {
    return _target;
}

- (void)forwardInvocation:(NSInvocation *)invocation {
    void *null = NULL;
    [invocation setReturnValue:&null];
}

- (NSMethodSignature *)methodSignatureForSelector:(SEL)selector {
    return [NSObject instanceMethodSignatureForSelector:@selector(init)];
}

- (BOOL)respondsToSelector:(SEL)aSelector {
    return [_target respondsToSelector:aSelector];
}

@end

@implementation AAEventMessageModel
@end

@implementation AAClickEventMessageModel
@end

@implementation AAMoveOverEventMessageModel
@end

/**
 *  The console output log
 */
#ifdef DEBUG // Debug status, open the LOG function
#define AADetailLog(fmt, ...) NSLog((@"-------> %@ [Line %d] \n"fmt "\n\n"), \
[[NSString stringWithFormat:@"%s",__FILE__] lastPathComponent], __LINE__, ##__VA_ARGS__);
#else // Release status, turn off the LOG function
#define AADetailLog(...)
#endif

static NSString * const kUserContentMessageNameClick = @"click";
static NSString * const kUserContentMessageNameMouseOver = @"mouseover";
static NSString * const kUserContentMessageNameCustomEvent = @"customevent";

@interface AAChartView() <
WKUIDelegate,
WKNavigationDelegate,
WKScriptMessageHandler
> {
    NSString  *_optionJson;
    BOOL _clickEventEnabled;
    BOOL _mouseOverEventEnabled;
    BOOL _customEventEnabled;
    NSString *_beforeDrawChartJavaScript;
    NSString *_afterDrawChartJavaScript;
}

@property (nonatomic, strong) AAWeakProxy *weakProxy;
@property (nonatomic, strong) id<NSObject> orientationObserver;

@end

@implementation AAChartView

#pragma mark - Initialization
- (instancetype)initWithFrame:(CGRect)frame {
    self = [self initConfigurationWithFrame:frame];
    if (self) {
        [self setupDelegate];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [self initConfigurationWithFrame:CGRectNull];
    if (self) {
        self.translatesAutoresizingMaskIntoConstraints = NO;
        [self setupDelegate];
    }
    return self;
}

- (instancetype)initConfigurationWithFrame:(CGRect)frame {
    WKWebViewConfiguration *config = [[WKWebViewConfiguration alloc] init];
    return [super initWithFrame:frame configuration:config];
}

- (void)setupDelegate {
    self.UIDelegate = self;
    self.navigationDelegate = self;
}


#pragma mark - Configure Chart View Content With AAChartModel
- (void)aa_drawChartWithChartModel:(AAChartModel *)chartModel {
    AAOptions *options = chartModel.aa_toAAOptions;
    [self aa_drawChartWithOptions:options];
}

- (void)aa_refreshChartWithChartModel:(AAChartModel *)chartModel {
    AAOptions *options = chartModel.aa_toAAOptions;
    [self aa_refreshChartWithOptions:options];
}

- (void)aa_onlyRefreshTheChartDataWithChartModelSeries:(NSArray<AASeriesElement *> *)series {
    [self aa_onlyRefreshTheChartDataWithOptionsSeries:series];
}

- (void)aa_onlyRefreshTheChartDataWithChartModelSeries:(NSArray<AASeriesElement *> *)series
                                             animation:(BOOL)animation {
    [self aa_onlyRefreshTheChartDataWithOptionsSeries:series animation:animation];
}


#pragma mark - Configure Chart View Content With AAOptions
- (void)aa_drawChartWithOptions:(AAOptions *)options {
    if (!_optionJson) {
        [self configureTheOptionsJsonStringWithAAOptions:options];
        NSURLRequest *URLRequest = [self getJavaScriptFileURLRequest];
        [self loadRequest:URLRequest];
    } else {
        [self aa_refreshChartWithOptions:options];
    }
}

- (void)aa_refreshChartWithOptions:(AAOptions *)options {
    [self configureTheOptionsJsonStringWithAAOptions:options];
    [self drawChart];
}

- (void)aa_onlyRefreshTheChartDataWithOptionsSeries:(NSArray<AASeriesElement *> *)series {
    [self aa_onlyRefreshTheChartDataWithOptionsSeries:series animation:true];
}

- (void)aa_onlyRefreshTheChartDataWithOptionsSeries:(NSArray<AASeriesElement *> *)series
                                          animation:(BOOL)animation {
    NSMutableArray *seriesDicArr = [NSMutableArray arrayWithCapacity:series.count];
    for (AASeriesElement *aaSeriesElement in series) {
        [seriesDicArr addObject:[AAJsonConverter dictionaryWithObjectInstance:aaSeriesElement]];
    }
    
    NSString *seriesJsonStr = [AAJsonConverter pureJsonStringWithJsonObject:seriesDicArr];
    NSString *jsStr = [NSString stringWithFormat:@"onlyRefreshTheChartDataWithSeries(%@,'%d')",
                       [self jsStringLiteralWithString:seriesJsonStr],
                       animation];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)aa_updateChartWithOptions:(id)options {
    [self aa_updateChartWithOptions:options redraw:false];
}

- (void)aa_updateChartWithOptions:(id)options redraw:(BOOL)redraw {
    BOOL isOptionsClass = [options isKindOfClass:[AAOptions class]];
    NSDictionary *optionsDic = [AAJsonConverter dictionaryWithObjectInstance:options];
    NSDictionary *finalOptionsDic;
    if (isOptionsClass) {
        finalOptionsDic = optionsDic;
    } else {
        NSString *classNameStr = NSStringFromClass([options class]);
        classNameStr = [classNameStr stringByReplacingOccurrencesOfString:@"AA"
                                                               withString:@""];
        
        //convert fisrt character to be lowercase string
        NSString *firstChar = [classNameStr substringToIndex:1];
        NSString *lowerFirstChar = [firstChar lowercaseString];
        classNameStr = [classNameStr substringFromIndex:1];
        NSString *finalClassNameStr = [NSString stringWithFormat:@"%@%@",
                                       lowerFirstChar,
                                       classNameStr];
        finalOptionsDic = @{finalClassNameStr:optionsDic};
    }
    
    NSString *optionsStr = [AAJsonConverter pureOptionsJsonStringWithOptionsInstance:finalOptionsDic];
    NSString *jsStr = [NSString stringWithFormat:@"updateChart(%@,'%d')",
                       [self jsStringLiteralWithString:optionsStr],
                       redraw];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)aa_addPointToChartSeriesElementWithElementIndex:(NSUInteger)elementIndex
                                                options:(id)options {
    [self aa_addPointToChartSeriesElementWithElementIndex:elementIndex
                                                  options:options
                                                    shift:true];
}

- (void)aa_addPointToChartSeriesElementWithElementIndex:(NSUInteger)elementIndex
                                                options:(id)options
                                                  shift:(BOOL)shift {
    [self aa_addPointToChartSeriesElementWithElementIndex:elementIndex
                                                  options:options
                                                   redraw:true
                                                    shift:shift
                                                animation:true];
}

- (void)aa_addPointToChartSeriesElementWithElementIndex:(NSUInteger)elementIndex
                                                options:(id)options
                                                 redraw:(BOOL)redraw
                                                  shift:(BOOL)shift
                                              animation:(BOOL)animation {
    NSString *optionsStr;
    if ([options isKindOfClass:[NSNumber class]]) {
        optionsStr = [NSString stringWithFormat:@"%@",options];
    } else if ([options isKindOfClass:[NSArray class]]) {
        optionsStr = [AAJsonConverter pureJsonStringWithJsonObject:options];
    } else {
        NSDictionary *dic = [AAJsonConverter dictionaryWithObjectInstance:options];
        optionsStr = [AAJsonConverter pureJsonStringWithJsonObject:dic];
    }
    
    NSString *jsStr = [NSString stringWithFormat:@"addPointToChartSeries('%tu',%@,'%d','%d','%d')",
                       elementIndex,
                       [self jsStringLiteralWithString:optionsStr],
                       redraw,
                       shift,
                       animation];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)aa_addPointsToChartSeriesArrayWithOptionsArray:(NSArray *)optionsArr {
    [self aa_addPointsToChartSeriesArrayWithOptionsArray:optionsArr shift:true animation:true];
}

- (void)aa_addPointsToChartSeriesArrayWithOptionsArray:(NSArray *)optionsArr
                                                 shift:(BOOL)shift
                                             animation:(BOOL)animation {
    [optionsArr enumerateObjectsUsingBlock:^(id  _Nonnull obj, NSUInteger idx, BOOL * _Nonnull stop) {
        [self aa_addPointToChartSeriesElementWithElementIndex:idx
                                                      options:obj
                                                       redraw:false
                                                        shift:shift
                                                    animation:false];
    }];
    [self aa_redrawWithAnimation:animation];
}

- (void)aa_addElementToChartSeriesWithElement:(AASeriesElement *)element {
    NSDictionary * elementDic = [AAJsonConverter dictionaryWithObjectInstance:element];
    NSString *elementStr = [AAJsonConverter pureJsonStringWithJsonObject:elementDic];
    NSString *jsStr = [NSString stringWithFormat:@"addElementToChartSeriesWithElement(%@)",
                       [self jsStringLiteralWithString:elementStr]];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)aa_removeElementFromChartSeriesWithElementIndex:(NSUInteger)elementIndex {
    NSString *jsStr = [NSString stringWithFormat:@"removeElementFromChartSeriesWithElementIndex('%tu')",
                       elementIndex];
    [self safeEvaluateJavaScriptString:jsStr];
}


- (void)aa_showTheSeriesElementContentWithSeriesElementIndex:(NSUInteger)elementIndex {
    NSString *jsStr = [NSString stringWithFormat:@"showTheSeriesElementContentWithIndex('%tu')",
                       elementIndex];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)aa_hideTheSeriesElementContentWithSeriesElementIndex:(NSUInteger)elementIndex {
    NSString *jsStr = [NSString stringWithFormat:@"hideTheSeriesElementContentWithIndex('%tu')",
                       elementIndex];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)aa_evaluateJavaScriptStringFunction:(NSString *)JavaScriptString {
    if (JavaScriptString.length == 0) {
        return;
    }
    NSString *trimmed = [JavaScriptString stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return;
    }
    // Compatible with @AAJSFunc((...)) which wraps the code in an outer pair of parentheses.
    // Avoid stripping an IIFE such as "(function(){...})()".
    if (trimmed.length >= 2 &&
        [trimmed hasPrefix:@"("] &&
        [trimmed hasSuffix:@")"] &&
        ![trimmed hasSuffix:@")()"]) {
        trimmed = [trimmed substringWithRange:NSMakeRange(1, trimmed.length - 2)];
    }
    
    NSString *jsFunctionNameStr = [NSString stringWithFormat:@"evaluateTheJavaScriptStringFunction(%@)",
                                   [self jsStringLiteralWithString:trimmed]];
    [self safeEvaluateJavaScriptString:jsFunctionNameStr];
}

- (void)aa_updateXAxisCategories:(NSArray *)categories {
    [self aa_updateXAxisCategories:categories redraw:true];
}

- (void)aa_updateXAxisCategories:(NSArray *)categories redraw:(BOOL)redraw {
    NSString *finalJSArrStr = [AAJsonConverter pureJsonStringWithJsonObject:categories ?: @[]];
    if (![finalJSArrStr hasPrefix:@"["]) {
        finalJSArrStr = @"[]";
    }
    finalJSArrStr = [finalJSArrStr stringByReplacingOccurrencesOfString:@"\u2028" withString:@"\\u2028"];
    finalJSArrStr = [finalJSArrStr stringByReplacingOccurrencesOfString:@"\u2029" withString:@"\\u2029"];
    
    NSString *jsFunctionStr = [NSString stringWithFormat:@"aaGlobalChart.xAxis[0].setCategories(%@,%@)",
                               finalJSArrStr,
                               redraw ? @"true" : @"false"];
    [self safeEvaluateJavaScriptString:jsFunctionStr];
}

- (void)aa_updateXAxisExtremesWithMin:(NSUInteger)min max:(NSUInteger)max {
    NSString *jsFuntionStr = [NSString stringWithFormat:@"aaGlobalChart.xAxis[0].setExtremes(%lu,%lu)",
                              min, max];
    [self safeEvaluateJavaScriptString:jsFuntionStr];
}

- (void)aa_redrawWithAnimation:(BOOL)animation {
    NSString *jsStr = [NSString stringWithFormat:@"redrawWithAnimation('%d')",animation];
    [self safeEvaluateJavaScriptString:jsStr];
}

#if TARGET_OS_IPHONE
- (void)aa_adaptiveScreenRotation {
    [self aa_adaptiveScreenRotationWithAnimation:nil];
}


- (void)aa_adaptiveScreenRotationWithAnimation:(AAAnimation *)animation {
    if (self.orientationObserver) {
        [[NSNotificationCenter defaultCenter] removeObserver:self.orientationObserver];
        self.orientationObserver = nil;
    }
    __weak __typeof__(self) weakSelf = self;
    self.orientationObserver = [[NSNotificationCenter defaultCenter] addObserverForName:UIDeviceOrientationDidChangeNotification
                                                                                 object:nil
                                                                                  queue:nil
                                                                             usingBlock:^(NSNotification * _Nonnull note) {
        //Delay execution by 0.01 seconds to prevent incorrect screen width and height obtained when the screen is rotated
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.01 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [weakSelf handleDeviceOrientationChangeEventWithAnimation:animation];
        });
    }];
}

- (void)handleDeviceOrientationChangeEventWithAnimation:(AAAnimation *)animation {
    [self aa_changeChartSizeWithWidth:self.frame.size.width
                               height:self.frame.size.height
                            animation:animation];
}
#endif

- (void)aa_changeChartSizeWithWidth:(CGFloat)width
                             height:(CGFloat)height
                          animation:(AAAnimation *)animation {
    NSString *animationJsonStr = [AAJsonConverter pureOptionsJsonStringWithOptionsInstance:animation];
    NSString *jsFuntionStr = [NSString stringWithFormat:@"changeChartSize('%f','%f',%@)",
                              width,
                              height,
                              [self jsStringLiteralWithString:animationJsonStr]];
    [self safeEvaluateJavaScriptString:jsFuntionStr];
}


- (NSURLRequest *)getJavaScriptFileURLRequest {
    NSString *resourcePath = [[NSBundle bundleForClass:[self class]] resourcePath];
    NSString *bundlePath = [resourcePath stringByAppendingPathComponent:@"/AAChartKit.bundle"];
    NSBundle *bundle = [NSBundle bundleWithPath:bundlePath];
    if (!bundle) { //installed manually
        bundle = [NSBundle mainBundle];
    }
    NSString *aaChartViewHtmlPath = [bundle pathForResource:@"AAChartView"
                                                     ofType:@"html"
                                                inDirectory:@"AAJSFiles.bundle"];
    NSAssert(aaChartViewHtmlPath.length > 0, @"Failed to get the loading path of `AAChartView.html` file, please check whether the importing method is correct or the file name is correct");
    NSURL *aaChartViewHtmlURL = [NSURL fileURLWithPath:aaChartViewHtmlPath];
    NSURLRequest *URLRequest = [[NSURLRequest alloc] initWithURL:aaChartViewHtmlURL];
    return URLRequest;
}

- (void)configurePlotOptionsSeriesPointEventsWithAAOptions:(AAOptions *)aaOptions {
    if (aaOptions.plotOptions == nil) {
        aaOptions.plotOptions = AAPlotOptions.new.seriesSet(AASeries.new.pointSet(AAPoint.new.eventsSet(AAPointEvents.new)));
    } else if (aaOptions.plotOptions.series == nil) {
        aaOptions.plotOptions.series = AASeries.new.pointSet(AAPoint.new.eventsSet(AAPointEvents.new));
    } else if (aaOptions.plotOptions.series.point == nil) {
        aaOptions.plotOptions.series.point = AAPoint.new.eventsSet(AAPointEvents.new);
    } else if (aaOptions.plotOptions.series.point.events == nil) {
        aaOptions.plotOptions.series.point.events = AAPointEvents.new;
    }
}

- (void)configureTheOptionsJsonStringWithAAOptions:(AAOptions *)aaOptions {
    if (aaOptions.beforeDrawChartJavaScript) {
        _beforeDrawChartJavaScript = aaOptions.beforeDrawChartJavaScript;
        aaOptions.beforeDrawChartJavaScript = nil;
    }
    if (aaOptions.afterDrawChartJavaScript) {
        _afterDrawChartJavaScript = aaOptions.afterDrawChartJavaScript;
        aaOptions.afterDrawChartJavaScript = nil;
    }
    
    if (_isClearBackgroundColor) {
        aaOptions.chart.backgroundColor = AAColor.clearColor;
    }
    
    if (_clickEventEnabled == true) {
        aaOptions.clickEventEnabled = true;
        [self configurePlotOptionsSeriesPointEventsWithAAOptions:aaOptions];
    }
    if (_mouseOverEventEnabled == true) {
        aaOptions.touchEventEnabled = true;
        if (_clickEventEnabled == false) {//避免重复调用配置方法
            [self configurePlotOptionsSeriesPointEventsWithAAOptions:aaOptions];
        }
    }
    
    _optionJson = [AAJsonConverter pureOptionsJsonStringWithOptionsInstance:aaOptions];
}

#pragma mark - WKUIDelegate
- (void)webView:(WKWebView *)webView runJavaScriptAlertPanelWithMessage:(NSString *)message initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(void))completionHandler {
#if TARGET_OS_IOS
    UIAlertController *alertController = [UIAlertController alertControllerWithTitle:@"JS WARNING" 
                                                                             message:message
                                                                      preferredStyle:UIAlertControllerStyleAlert];
    
    UIAlertAction *okayAction = [UIAlertAction actionWithTitle:@"Okay" 
                                                         style:UIAlertActionStyleDefault
                                                       handler:^(UIAlertAction *action) {
        completionHandler();
    }];
    [alertController addAction:okayAction];
    
    UIViewController *presentingViewController = [self nextUIViewController];
    if (!presentingViewController) {
        AADetailLog(@"Unable to present UIAlertController from AAChartView. Completing JavaScript alert handler.");
        completionHandler();
        return;
    }
    
    [presentingViewController presentViewController:alertController
                                           animated:YES
                                         completion:nil];
    
#elif TARGET_OS_MAC
    NSAlert *alert = [[NSAlert alloc] init];
    alert.alertStyle = NSAlertStyleWarning;
    alert.messageText = @"JS WARNING";
    alert.informativeText = message;
    [alert addButtonWithTitle:@"Okay"];
    
    [alert beginSheetModalForWindow:[NSApplication sharedApplication].mainWindow 
                  completionHandler:^(NSModalResponse response) {
        if (response == NSModalResponseOK) {
            completionHandler();
        }
    }];
#endif
}

#if TARGET_OS_IOS
- (UIViewController *)nextUIViewController {
    UIResponder *responder = self;
    while (responder != nil) {
        if ([responder isKindOfClass:[UIViewController class]]) {
            return (UIViewController *)responder;
        }
        responder = [responder nextResponder];
    }
    return nil;
}
#endif

#pragma mark - AAChartView Event Handler
- (void)didFinishLoadHandler:(AADidFinishLoadBlock)handler {
    self.didFinishLoadBlock = handler;
}

- (void)clickEventHandler:(AAClickEventBlock)handler {
    self.clickEventBlock = handler;
}

- (void)moveOverEventHandler:(AAMoveOverEventBlock)handler {
    self.moveOverEventBlock = handler;
}

- (void)didReceiveScriptMessageHandler:(AADidReceiveScriptMessageBlock)handler {
    self.didReceiveScriptMessageBlock = handler;
}

#pragma mark - WKNavigationDelegate
- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [self drawChart];
    
    if (self.didFinishLoadBlock) {
        self.didFinishLoadBlock(self);
        return;
    }
    
    if (self.delegate) {
        if ([self.delegate respondsToSelector:@selector(aaChartViewDidFinishLoad:)]) {
            [self.delegate aaChartViewDidFinishLoad:self];
        }
    }
}

- (void)drawChart {
    if (_beforeDrawChartJavaScript) {
        [self safeEvaluateJavaScriptString:_beforeDrawChartJavaScript];
        
        //console 输出一下_beforeDrawChartJavaScript，方便调试
        AADetailLog(@"Before Drawing Chart JavaScript String: %@",_beforeDrawChartJavaScript);
        
        //beforeDrawChartJavaScript 执行完毕后置空，防止重复调用
        _beforeDrawChartJavaScript = nil;
    }

    NSString *jsStr = [NSString stringWithFormat:@"loadTheHighChartView(%@,'%f','%f')",
                       [self jsStringLiteralWithString:_optionJson],
                       self.contentWidth,
                       self.contentHeight];
    [self safeEvaluateJavaScriptString:jsStr];
    
    if (_afterDrawChartJavaScript) {
        [self safeEvaluateJavaScriptString:_afterDrawChartJavaScript];
        
        //console 输出一下_afterDrawChartJavaScript，方便调试
        AADetailLog(@"After Drawing Chart JavaScript String: %@",_afterDrawChartJavaScript);
        
        //afterDrawChartJavaScript 执行完毕后置空，防止重复调用
        _afterDrawChartJavaScript = nil;
    }
}

#pragma mark - WKScriptMessageHandler
- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if ([message.name isEqualToString:kUserContentMessageNameClick]) {
        AAClickEventMessageModel *eventMessageModel = [self eventMessageModelWithClass:[AAClickEventMessageModel class]
                                                                           messageBody:message.body];
        if (self.clickEventBlock) {
            self.clickEventBlock(self, eventMessageModel);
            return;
        }
        
        if ([self.delegate respondsToSelector:@selector(aaChartView:clickEventWithMessage:)]) {
            [self.delegate aaChartView:self clickEventWithMessage:eventMessageModel];
        }
    } else if ([message.name isEqualToString:kUserContentMessageNameMouseOver]) {
        AAMoveOverEventMessageModel *eventMessageModel = [self eventMessageModelWithClass:[AAMoveOverEventMessageModel class]
                                                                              messageBody:message.body];
        if (self.moveOverEventBlock) {
            self.moveOverEventBlock(self, eventMessageModel);
            return;
        }
        
        if ([self.delegate respondsToSelector:@selector(aaChartView:moveOverEventWithMessage:)]) {
            [self.delegate aaChartView:self moveOverEventWithMessage:eventMessageModel];
        }
    } else if ([message.name isEqualToString:kUserContentMessageNameCustomEvent]) {
        if (self.didReceiveScriptMessageBlock) {
            self.didReceiveScriptMessageBlock(self, message);
            return;
        }
        
        if ([self.delegate respondsToSelector:@selector(aaChartView:didReceiveScriptMessage:)]) {
            [self.delegate aaChartView:self didReceiveScriptMessage:message];
        }
    }
}

- (__kindof AAEventMessageModel *)eventMessageModelWithClass:(Class)modelClass messageBody:(id)messageBody {
    AAEventMessageModel *eventMessageModel = [[modelClass alloc] init];
    if (![messageBody isKindOfClass:[NSDictionary class]]) {
        return eventMessageModel;
    }
    NSDictionary *bodyDic = (NSDictionary *)messageBody;
    eventMessageModel.name = bodyDic[@"name"];
    eventMessageModel.x = bodyDic[@"x"];
    eventMessageModel.y = bodyDic[@"y"];
    eventMessageModel.category = bodyDic[@"category"];
    eventMessageModel.offset = bodyDic[@"offset"];
    id indexObj = bodyDic[@"index"];
    if ([indexObj respondsToSelector:@selector(unsignedIntegerValue)]) {
        eventMessageModel.index = [indexObj unsignedIntegerValue];
    }
    return eventMessageModel;
}


- (NSString *)jsStringLiteralWithString:(NSString *)string {
    NSString *safeString = string ?: @"";
    NSData *data = [NSJSONSerialization dataWithJSONObject:@[safeString]
                                                   options:kNilOptions
                                                     error:nil];
    if (!data) {
        return @"\"\"";
    }
    NSString *jsonArrayString = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (jsonArrayString.length < 2) {
        return @"\"\"";
    }
    NSString *literal = [jsonArrayString substringWithRange:NSMakeRange(1, jsonArrayString.length - 2)];
    literal = [literal stringByReplacingOccurrencesOfString:@"\u2028" withString:@"\\u2028"];
    literal = [literal stringByReplacingOccurrencesOfString:@"\u2029" withString:@"\\u2029"];
    return literal;
}

- (void)safeEvaluateJavaScriptString:(NSString *)functionNameStr {
    if (!_optionJson) {
        AADetailLog("💀💀💀AAChartView did not finish loading!!!")
        return;
    }
    
    [self evaluateJavaScript:functionNameStr completionHandler:^(id item, NSError * _Nullable error) {
#if DEBUG
        if (!error) return;
        NSMutableDictionary *errorDic = [NSMutableDictionary dictionary];
        [errorDic setValue:error.domain forKey:@"domain"];
        [errorDic setValue:@(error.code) forKey:@"code"];
        [errorDic setValue:error.userInfo forKey:@"userInfo"];
        
        NSString *basicErrorInfo = @"                                                     \n\
☠️☠️💀☠️☠️WARNING!!!!!!!!!!!!!!!!!! JS ERROR WARNING !!!!!!!!!!!!!!!!!!WARNING☠️☠️💀☠️☠️\n\
⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩⇩\n\
------------------------------------------------------------------------------------------\n\
%@                                                                                         \n\
------------------------------------------------------------------------------------------ \n\
⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧⇧\n\
☠️☠️💀☠️☠️WARNING!!!!!!!!!!!!!!!!!! JS ERROR WARNING !!!!!!!!!!!!!!!!!!WARNING☠️☠️💀☠️☠️";
        
        NSString *errorInfoStr = [NSString stringWithFormat:basicErrorInfo,errorDic];
        NSLog(@"%@",errorInfoStr);
#endif
    }];
}

#pragma mark -- Setter Method
#if TARGET_OS_IPHONE
- (void)setContentInsetAdjustmentBehavior:(UIScrollViewContentInsetAdjustmentBehavior)contentInsetAdjustmentBehavior {
    _contentInsetAdjustmentBehavior = contentInsetAdjustmentBehavior;
    self.scrollView.contentInsetAdjustmentBehavior = _contentInsetAdjustmentBehavior;
}

- (void)setScrollEnabled:(BOOL)scrollEnabled {
    _scrollEnabled = scrollEnabled;
    self.scrollView.scrollEnabled = _scrollEnabled;
}
#endif


- (void)setIsClearBackgroundColor:(BOOL)isClearBackgroundColor {
    _isClearBackgroundColor = isClearBackgroundColor;
#if TARGET_OS_IPHONE
    if (_isClearBackgroundColor) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
    } else {
        self.backgroundColor = [UIColor whiteColor];
        self.opaque = YES;
    }
#elif TARGET_OS_MAC
    if (_isClearBackgroundColor) {
        self.layer.backgroundColor = [NSColor clearColor].CGColor;
        self.layer.opaque = NO;
    } else {
        self.layer.backgroundColor = [NSColor whiteColor].CGColor;
        self.layer.opaque = YES;
    }
#endif
}

- (void)setContentWidth:(CGFloat)contentWidth {
    _contentWidth = contentWidth;
    NSString *jsStr = [NSString stringWithFormat:@"setTheChartViewContentWidth('%f')",
                       _contentWidth];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)setContentHeight:(CGFloat)contentHeight {
    _contentHeight = contentHeight;
    NSString *jsStr = [NSString stringWithFormat:@"setTheChartViewContentHeight('%f')",
                       _contentHeight];
    [self safeEvaluateJavaScriptString:jsStr];
}

- (void)setChartSeriesHidden:(BOOL)chartSeriesHidden {
    _chartSeriesHidden = chartSeriesHidden;
    NSString *jsStr = [NSString stringWithFormat:@"setChartSeriesHidden('%d')",
                       _chartSeriesHidden];
    [self safeEvaluateJavaScriptString:jsStr];
}


- (void)setDelegate:(id<AAChartViewEventDelegate>)delegate {
    NSAssert(_optionJson == nil, @"You should set delegate before drawing chart");
    _delegate = delegate;
    
    if (self.delegate && [self.delegate respondsToSelector:@selector(aaChartView:clickEventWithMessage:)]) {
        _clickEventEnabled = true;
        [self addClickEventMessageHandler];
    }
    
    if (self.delegate && ([self.delegate respondsToSelector:@selector(aaChartView:moveOverEventWithMessage:)])) {
        _mouseOverEventEnabled = true;
        [self addMouseOverEventMessageHandler];
    }
    
    if (self.delegate && [self.delegate respondsToSelector:@selector((aaChartView:didReceiveScriptMessage:))]) {
        _customEventEnabled = true;
        [self addCustomEventMessageHandler];
    }
}

- (void)setClickEventBlock:(AAClickEventBlock)clickEventBlock {
    NSAssert(_optionJson == nil, @"You should set clickEventBlock before drawing chart");
    _clickEventBlock = clickEventBlock;
    if (self.clickEventBlock) {
        _clickEventEnabled = true;
        [self addClickEventMessageHandler];
    }
}

- (void)setMoveOverEventBlock:(AAMoveOverEventBlock)moveOverEventBlock {
    NSAssert(_optionJson == nil, @"You should set moveOverEventBlock before drawing chart");
    _moveOverEventBlock = moveOverEventBlock;
    if (self.moveOverEventBlock) {
        _mouseOverEventEnabled = true;
        [self addMouseOverEventMessageHandler];
    }
}

- (void)setDidReceiveScriptMessageBlock:(AADidReceiveScriptMessageBlock)didReceiveScriptMessageBlock {
    NSAssert(_optionJson == nil, @"You should set didReceiveScriptMessageBlock before drawing chart");
    _didReceiveScriptMessageBlock = didReceiveScriptMessageBlock;
    if (self.didReceiveScriptMessageBlock) {
        _customEventEnabled = true;
        [self addCustomEventMessageHandler];
    }
}

- (void)addClickEventMessageHandler {
    [self.configuration.userContentController removeScriptMessageHandlerForName:kUserContentMessageNameClick];
    [self.configuration.userContentController addScriptMessageHandler:(id<WKScriptMessageHandler>)self.weakProxy
                                                                 name:kUserContentMessageNameClick];
}

- (void)addMouseOverEventMessageHandler {
    [self.configuration.userContentController removeScriptMessageHandlerForName:kUserContentMessageNameMouseOver];
    [self.configuration.userContentController addScriptMessageHandler:(id<WKScriptMessageHandler>)self.weakProxy
                                                                 name:kUserContentMessageNameMouseOver];
}

- (void)addCustomEventMessageHandler {
    [self.configuration.userContentController removeScriptMessageHandlerForName:kUserContentMessageNameCustomEvent];
    [self.configuration.userContentController addScriptMessageHandler:(id<WKScriptMessageHandler>)self.weakProxy
                                                                 name:kUserContentMessageNameCustomEvent];
}

#pragma mark -- Getter Method
- (AAWeakProxy *)weakProxy {
    if (!_weakProxy) {
        _weakProxy = [AAWeakProxy proxyWithTarget:self];
    }
    return _weakProxy;
}

- (void)dealloc {
    [self.configuration.userContentController removeScriptMessageHandlerForName:kUserContentMessageNameClick];
    [self.configuration.userContentController removeScriptMessageHandlerForName:kUserContentMessageNameMouseOver];
    [self.configuration.userContentController removeScriptMessageHandlerForName:kUserContentMessageNameCustomEvent];
    [self.configuration.userContentController removeAllUserScripts];
    if (_orientationObserver) {
        [[NSNotificationCenter defaultCenter] removeObserver:_orientationObserver];
        _orientationObserver = nil;
    }
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    AADetailLog("👻👻👻 AAChartView instance %p has been destroyed!", self);
}

@end



