//
//  AAChartKitTests.m
//  AAChartKitTests
//
//  Created by An An on 17/3/13.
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
 * -------------------------------------------------------------------------------
 * And if you want to contribute for this project, please contact me as well
 * GitHub        : https://github.com/AAChartModel
 * StackOverflow : https://stackoverflow.com/users/12302132/codeforu
 * JianShu       : https://www.jianshu.com/u/f1e6753d4254
 * SegmentFault  : https://segmentfault.com/u/huanghunbieguan
 *
 * -------------------------------------------------------------------------------
 
 */

#import <XCTest/XCTest.h>
#import <JavaScriptCore/JavaScriptCore.h>
#import "BasicChartComposer.h"
#import "AAChartView.h"
#import "AAJsonConverter.h"

@interface AATestCapturingChartView : AAChartView
@property (nonatomic, strong) NSMutableArray<NSString *> *capturedJavaScripts;
- (void)aa_markLoadedForTesting;
@end

@interface AAChartView (TestingPrivate)
- (void)drawChart;
@end

@implementation AATestCapturingChartView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _capturedJavaScripts = [NSMutableArray array];
    }
    return self;
}

- (void)aa_markLoadedForTesting {
    // aa_drawChartWithOptions: sets _optionJson and triggers loadRequest;
    // aa_refreshChartWithOptions: sets _optionJson and calls drawChart synchronously.
}

- (void)evaluateJavaScript:(NSString *)javaScriptString completionHandler:(void (^)(id, NSError *))completionHandler {
    [self.capturedJavaScripts addObject:javaScriptString ?: @""];
    if (completionHandler) {
        completionHandler(nil, nil);
    }
}

@end

@interface AAChartKitTests : XCTestCase

@end

@implementation AAChartKitTests

- (void)setUp {
    [super setUp];
    // Put setup code here. This method is called before the invocation of each test method in the class.
}

- (void)tearDown {
    // Put teardown code here. This method is called after the invocation of each test method in the class.
    [super tearDown];
}

- (void)testConvertToAAChartTypeMapsEachBasicChartType {
    NSArray<NSString *> *expectedChartTypes = @[
        AAChartTypeColumn,
        AAChartTypeBar,
        AAChartTypeArea,
        AAChartTypeAreaspline,
        AAChartTypeLine,
        AAChartTypeSpline,
        AAChartTypeLine,
        AAChartTypeArea,
        AAChartTypeScatter,
    ];

    for (NSInteger chartType = BasicChartVCChartTypeColumn; chartType <= BasicChartVCChartTypeScatter; chartType++) {
        XCTAssertEqualObjects([BasicChartComposer convertToAAChartType:(BasicChartVCChartType)chartType],
                              expectedChartTypes[(NSUInteger)chartType]);
    }
}

- (void)testConfigureChartModelWithColumnAppliesBaseAndColumnStyle {
    AAChartModel *chartModel = [BasicChartComposer configureChartModelWithChartType:BasicChartVCChartTypeColumn];

    XCTAssertEqualObjects(chartModel.chartType, AAChartTypeColumn);
    XCTAssertEqual(chartModel.animationType, AAChartAnimationEaseOutCubic);
    XCTAssertEqualObjects(chartModel.animationDuration, @1200);
    XCTAssertEqualObjects(chartModel.tooltipValueSuffix, @"℃");
    XCTAssertEqualObjects(chartModel.categories.firstObject, @"Java");
    XCTAssertEqual(chartModel.categories.count, 13);
    XCTAssertEqual(chartModel.series.count, 4);
    XCTAssertEqual(chartModel.yAxisPlotLines.count, 3);
}

- (void)testConfigureChartModelWithAreasplineUsesAreasplineSpecificSeries {
    AAChartModel *chartModel = [BasicChartComposer configureChartModelWithChartType:BasicChartVCChartTypeAreaspline];

    XCTAssertEqualObjects(chartModel.chartType, AAChartTypeAreaspline);
    XCTAssertEqualObjects(chartModel.markerSymbolStyle, AAChartSymbolStyleTypeInnerBlank);
    XCTAssertEqualObjects(chartModel.xAxisTickInterval, @3);
    XCTAssertEqual(chartModel.series.count, 4);

    AASeriesElement *firstSeries = chartModel.series.firstObject;
    XCTAssertEqualObjects(firstSeries.name, @"Predefined symbol");
    XCTAssertEqual(((NSArray *)firstSeries.data).count, 24);
}

- (void)testConfigureChartModelWithSplineHidesMarkersAndUsesSplineSamples {
    AAChartModel *chartModel = [BasicChartComposer configureChartModelWithChartType:BasicChartVCChartTypeSpline];

    XCTAssertEqualObjects(chartModel.chartType, AAChartTypeSpline);
    XCTAssertEqualObjects(chartModel.markerSymbolStyle, AAChartSymbolStyleTypeBorderBlank);
    XCTAssertEqualObjects(chartModel.markerRadius, @0);
    XCTAssertEqual(chartModel.series.count, 4);

    AASeriesElement *firstSeries = chartModel.series.firstObject;
    XCTAssertEqualObjects(firstSeries.name, @"2017");
    XCTAssertEqualObjects(firstSeries.lineWidth, @5);
    XCTAssertEqual(((NSArray *)firstSeries.data).count, 6);
}

- (void)testConfigureChartModelWithStepLineMarksEachSeriesAsStep {
    AAChartModel *chartModel = [BasicChartComposer configureChartModelWithChartType:BasicChartVCChartTypeStepLine];

    XCTAssertEqualObjects(chartModel.chartType, AAChartTypeLine);
    XCTAssertFalse(chartModel.yAxisVisible);
    XCTAssertEqualObjects(chartModel.markerSymbolStyle, AAChartSymbolStyleTypeBorderBlank);
    XCTAssertEqual(chartModel.series.count, 3);
    XCTAssertTrue([self aa_chartModelSeriesHaveStep:chartModel.series]);
}

- (void)testConfigureChartModelWithScatterKeepsBaseSeriesWithoutStepMarkers {
    AAChartModel *chartModel = [BasicChartComposer configureChartModelWithChartType:BasicChartVCChartTypeScatter];

    XCTAssertEqualObjects(chartModel.chartType, AAChartTypeScatter);
    XCTAssertTrue(chartModel.yAxisVisible);
    XCTAssertEqualObjects(chartModel.markerRadius, @5);
    XCTAssertEqual(chartModel.series.count, 4);
    XCTAssertFalse([self aa_chartModelSeriesHaveStep:chartModel.series]);
}

- (BOOL)aa_chartModelSeriesHaveStep:(NSArray<AASeriesElement *> *)series {
    for (AASeriesElement *seriesElement in series) {
        if ([seriesElement.step respondsToSelector:@selector(boolValue)] && [seriesElement.step boolValue]) {
            return YES;
        }
    }

    return NO;
}

- (void)testToPureJSStringPreservesQuotesBackslashesAndNewlinesWithoutDoubleEscaping {
    NSString *jsFunc = @"function () { return 'Alice\\'s \"chart\"\\n' + 1; }";
    NSString *pureJS = [jsFunc aa_toPureJSString];

    XCTAssertTrue([pureJS hasPrefix:@"("]);
    XCTAssertTrue([pureJS hasSuffix:@")"]);

    JSContext *context = [[JSContext alloc] init];
    JSValue *fn = [context evaluateScript:pureJS];
    XCTAssertNil(context.exception);
    JSValue *result = [fn callWithArguments:@[]];
    XCTAssertNil(context.exception);
    XCTAssertEqualObjects([result toString], @"Alice's \"chart\"\n1");
}

- (void)testDrawAndUpdateWithSingleQuotesBackslashesAndNewlinesProduceValidJS {
    AATestCapturingChartView *chartView = [[AATestCapturingChartView alloc] initWithFrame:CGRectMake(0, 0, 320, 240)];
    AAOptions *options = AAOptions.new
        .titleSet(AATitle.new.textSet(@"Alice's \"Special\" \\ Chart\nLine2"))
        .xAxisSet(AAXAxis.new.categoriesSet(@[@"Jan'1", @"Feb\"2", @"Mar\\3"]))
        .tooltipSet(AATooltip.new.formatterSet(@AAJSFunc(function () { return 'tip: ' + this.y; })))
        .seriesSet(@[
            AASeriesElement.new
                .nameSet(@"O'Reilly")
                .dataSet(@[@1, @2, @3])
        ]);

    [chartView aa_refreshChartWithOptions:options];
    XCTAssertEqual(chartView.capturedJavaScripts.count, 1);

    JSContext *context = [[JSContext alloc] init];
    [context evaluateScript:
     @"var capturedOptions = null;"
     @"function loadTheHighChartView(sender, w, h) {"
     @"  capturedOptions = JSON.parse(sender, function(k, v) {"
     @"    if (typeof v === 'string' && v.indexOf('function') !== -1) { return eval(v); }"
     @"    return v;"
     @"  });"
     @"}"];
    [context evaluateScript:chartView.capturedJavaScripts.firstObject];
    XCTAssertNil(context.exception, @"JS threw exception: %@", context.exception);

    JSValue *parsed = context[@"capturedOptions"];
    XCTAssertEqualObjects([parsed[@"title"][@"text"] toString], @"Alice's \"Special\" \\ Chart\nLine2");
    XCTAssertEqualObjects([parsed[@"series"][0][@"name"] toString], @"O'Reilly");
    XCTAssertEqualObjects([parsed[@"xAxis"][@"categories"][0] toString], @"Jan'1");
    XCTAssertTrue([[parsed[@"tooltip"][@"formatter"] toString] containsString:@"function"]);

    // Test aa_updateXAxisCategories:redraw: with quotes and backslashes
    [chartView.capturedJavaScripts removeAllObjects];
    [chartView aa_updateXAxisCategories:@[@"A's", @"B\\C", @"D\nE"] redraw:YES];
    XCTAssertEqual(chartView.capturedJavaScripts.count, 1);

    [context evaluateScript:
     @"var updatedCats = null, updatedRedraw = null;"
     @"var aaGlobalChart = { xAxis: [{ setCategories: function(c, r) { updatedCats = c; updatedRedraw = r; } }] };"];
    [context evaluateScript:chartView.capturedJavaScripts.firstObject];
    XCTAssertNil(context.exception, @"setCategories JS threw exception: %@", context.exception);
    XCTAssertEqualObjects([context[@"updatedCats"][0] toString], @"A's");
    XCTAssertEqualObjects([context[@"updatedCats"][1] toString], @"B\\C");
    XCTAssertEqualObjects([context[@"updatedCats"][2] toString], @"D\nE");
    XCTAssertTrue([context[@"updatedRedraw"] toBool]);
}

- (void)testEvaluateJavaScriptStringFunctionHandlesShortEmptyAndQuotedStringsSafely {
    AATestCapturingChartView *chartView = [[AATestCapturingChartView alloc] initWithFrame:CGRectMake(0, 0, 320, 240)];
    [chartView aa_refreshChartWithOptions:AAOptions.new.titleSet(AATitle.new.textSet(@"Init"))];
    [chartView.capturedJavaScripts removeAllObjects];

    // Empty / whitespace / short strings must not crash with NSRangeException
    XCTAssertNoThrow([chartView aa_evaluateJavaScriptStringFunction:@""]);
    XCTAssertNoThrow([chartView aa_evaluateJavaScriptStringFunction:@"   "]);
    XCTAssertNoThrow([chartView aa_evaluateJavaScriptStringFunction:@"1"]);
    XCTAssertNoThrow([chartView aa_evaluateJavaScriptStringFunction:@"()"]);
    XCTAssertEqual(chartView.capturedJavaScripts.count, 2); // "1" and "()"

    [chartView.capturedJavaScripts removeAllObjects];

    // Macro-style wrapped function + single quotes inside body
    NSString *wrappedFunc = @"(function buildMsg() { return \"Alice's\" + ' chart'; } globalThis_msg = buildMsg();)";
    [chartView aa_evaluateJavaScriptStringFunction:wrappedFunc];
    XCTAssertEqual(chartView.capturedJavaScripts.count, 1);

    JSContext *context = [[JSContext alloc] init];
    [context evaluateScript:@"var globalThis_msg = ''; function evaluateTheJavaScriptStringFunction(s) { eval(s); }"];
    [context evaluateScript:chartView.capturedJavaScripts.firstObject];
    XCTAssertNil(context.exception, @"eval JS threw exception: %@", context.exception);
    XCTAssertEqualObjects([context[@"globalThis_msg"] toString], @"Alice's chart");
}

@end
