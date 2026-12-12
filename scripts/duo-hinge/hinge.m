// 아이폰 듀오 시뮬레이터의 경첩을 원하는 각도로 움직이는 테스트용 도구입니다.
// (앱에는 들어가지 않습니다. CI 에서 펼친 화면을 시험할 때만 씁니다.)
//
// Xcode 27.1 의 simctl 에는 듀오를 접고 펴는 명령이 없습니다. 대신 시뮬레이터 안의
// SpringBoard 가 제공하는 시험용 서비스(com.apple.springboard.sbdisplay)에 요청하면
// 실제로 접고 펼 때와 같은 경로로 화면이 전환됩니다.
//
// 이 방법은 devicehubctl 의 hinge 도우미에서 가져왔습니다.
//   https://github.com/ChrisThoma/devicehubctl
//   MIT License, Copyright (c) 2026 Chris Thoma (전문은 LICENSE)
//
// 빌드와 실행은 scripts/duo-hinge/hinge.sh 를 보세요.
// 사용법: hinge <각도 0~180>[:<걸리는 시간(초)>] ...   (180 = 완전히 펼침, 0 = 접음)
#import <Foundation/Foundation.h>
#import <dlfcn.h>

typedef struct { long long w[8]; } Swap;  // SBFDisplayToolSwapSettings (64바이트)

@interface SBSDisplayToolServiceConnection : NSObject
- (void)swapDisplayWithSettings:(Swap)settings completionHandler:(void (^)(NSError *))completion;
- (void)unlockForTestingWithCompletion:(void (^)(void))completion;
@end

static NSError *await(void (^call)(void (^)(NSError *))) {
  __block NSError *result = nil;
  dispatch_semaphore_t done = dispatch_semaphore_create(0);
  call(^(NSError *error) { result = error; dispatch_semaphore_signal(done); });
  if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 120 * NSEC_PER_SEC))) {
    return [NSError errorWithDomain:@"hinge" code:1 userInfo:@{NSLocalizedDescriptionKey: @"SpringBoard didn't answer"}];
  }
  return result;
}

int main(int argc, char **argv) { @autoreleasepool {
  dlopen("/System/Library/PrivateFrameworks/SpringBoardServices.framework/SpringBoardServices", RTLD_NOW);
  void *foundation = dlopen("/System/Library/PrivateFrameworks/SpringBoardFoundation.framework/SpringBoardFoundation", RTLD_NOW);
  BOOL (*parseSwap)(NSArray *, Swap *, NSError **) = dlsym(foundation, "SBFDisplayToolSwapSettingsFromArguments");
  Class connectionClass = NSClassFromString(@"SBSDisplayToolServiceConnection");
  if (!parseSwap || !connectionClass || argc < 2) {
    fprintf(stderr, "This simulator runtime has no hinge test service.\n");
    return 3;
  }
  SBSDisplayToolServiceConnection *connection = [connectionClass new];
  for (int i = 1; i < argc; i++) {
    NSArray *parts = [@(argv[i]) componentsSeparatedByString:@":"];
    double degrees = [parts[0] doubleValue];
    double seconds = parts.count > 1 ? [parts[1] doubleValue] : 1;
    NSArray *arguments = @[
      [NSString stringWithFormat:@"-position=%.6f", degrees / 180],
      [NSString stringWithFormat:@"-duration=%g", seconds],
      @"-wait",
    ];
    Swap settings = {0};
    NSError *error = nil;
    if (!parseSwap(arguments, &settings, &error)) {
      fprintf(stderr, "%s\n", error.localizedDescription.UTF8String);
      return 2;
    }
    error = await(^(void (^reply)(NSError *)) { [connection swapDisplayWithSettings:settings completionHandler:reply]; });
    if (error) {
      fprintf(stderr, "%s: %s\n", argv[i], error.localizedDescription.UTF8String);
      return 1;
    }
    printf("hinge %s done\n", argv[i]);
    fflush(stdout);
  }
  // 시험용 잠금을 풀어 둡니다(풀지 않으면 최대 10초 동안 다른 조작이 무시됩니다).
  dispatch_semaphore_t unlocked = dispatch_semaphore_create(0);
  [connection unlockForTestingWithCompletion:^{ dispatch_semaphore_signal(unlocked); }];
  dispatch_semaphore_wait(unlocked, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC));
  return 0;
} }
