#import "RCTPoseDetection.h"

#import <react/renderer/components/PoseDetectionSpec/ComponentDescriptors.h>
#import <react/renderer/components/PoseDetectionSpec/EventEmitters.h>
#import <react/renderer/components/PoseDetectionSpec/Props.h>
#import <react/renderer/components/PoseDetectionSpec/RCTComponentViewHelpers.h>

#import <WebKit/WebKit.h>
#import <AVFoundation/AVFoundation.h>
#import <MediaPipeTasksVision/MediaPipeTasksVision.h>
#import <React-RCTAppDelegate/RCTDefaultReactNativeFactoryDelegate.h>
#import <ReactAppDependencyProvider/RCTAppDependencyProvider.h>
#import "Posedetection-Swift.h"

using namespace facebook::react;

@interface RCTPoseDetection () <RCTPoseDetectionViewProtocol, RCTPoseDetectionViewDelegate>

@end

@implementation RCTPoseDetection {
  RCTPoseDetectionView *_view;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider
{
  return concreteComponentDescriptorProvider<PoseDetectionComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame
{
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const PoseDetectionProps>();
    _props = defaultProps;

    _view = [[RCTPoseDetectionView alloc] initWithFrame:self.bounds];
    _view.delegate = self;
    self.contentView = _view;
  }

  return self;
}

- (void)updateProps:(Props::Shared const &)props oldProps:(Props::Shared const &)oldProps
{
  const auto &oldViewProps = *std::static_pointer_cast<const PoseDetectionProps>(_props);
  const auto &newViewProps = *std::static_pointer_cast<const PoseDetectionProps>(props);

  if (oldViewProps.sourceURL != newViewProps.sourceURL) {
    _view.sourceURL = [NSString stringWithUTF8String:newViewProps.sourceURL.c_str()];
  }
  if (oldViewProps.face != newViewProps.face) {
    _view.face = newViewProps.face;
  }
  if (oldViewProps.leftArm != newViewProps.leftArm) {
    _view.leftArm = newViewProps.leftArm;
  }
  if (oldViewProps.rightArm != newViewProps.rightArm) {
    _view.rightArm = newViewProps.rightArm;
  }
  if (oldViewProps.leftWrist != newViewProps.leftWrist) {
    _view.leftWrist = newViewProps.leftWrist;
  }
  if (oldViewProps.rightWrist != newViewProps.rightWrist) {
    _view.rightWrist = newViewProps.rightWrist;
  }
  if (oldViewProps.torso != newViewProps.torso) {
    _view.torso = newViewProps.torso;
  }
  if (oldViewProps.leftLeg != newViewProps.leftLeg) {
    _view.leftLeg = newViewProps.leftLeg;
  }
  if (oldViewProps.rightLeg != newViewProps.rightLeg) {
    _view.rightLeg = newViewProps.rightLeg;
  }
  if (oldViewProps.leftAnkle != newViewProps.leftAnkle) {
    _view.leftAnkle = newViewProps.leftAnkle;
  }
  if (oldViewProps.rightAnkle != newViewProps.rightAnkle) {
    _view.rightAnkle = newViewProps.rightAnkle;
  }
  if (oldViewProps.frameLimit != newViewProps.frameLimit) {
    _view.frameLimit = newViewProps.frameLimit;
  }
  if (oldViewProps.hideSkeleton != newViewProps.hideSkeleton) {
    _view.hideSkeleton = newViewProps.hideSkeleton;
  }
  if (oldViewProps.poseStarted != newViewProps.poseStarted) {
    // poseStarted can be used here if needed or passed to _view
  }

  
  [super updateProps:props oldProps:oldProps];
}

- (void)handleCommand:(const NSString *)commandName args:(const NSArray *)args
{
  RCTPoseDetectionHandleCommand(self, commandName, args);
}

- (void)switchCamera
{
    [_view switchCamera];
}

- (void)create:(NSInteger)viewId
{
    // Not needed for iOS as much but defined in spec
}

#pragma mark - RCTPoseDetectionViewDelegate

- (void)didDetectLandmarksWithResult:(NSDictionary<NSString *,id> * _Nonnull)result {
    if (_eventEmitter != nullptr) {
        NSError *error;
        NSData *jsonData = [NSJSONSerialization dataWithJSONObject:result options:0 error:&error];
        NSString *jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];

        if (jsonString) {
            std::dynamic_pointer_cast<const PoseDetectionEventEmitter>(_eventEmitter)
                ->onLandmark(PoseDetectionEventEmitter::OnLandmark{
                    .landmark = std::string([jsonString UTF8String])
                });
        }
    }
}



@end

Class<RCTComponentViewProtocol> PoseDetectionCls(void)
{
  return RCTPoseDetection.class;
}
