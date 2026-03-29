import type { HostComponent, ViewProps, CodegenTypes } from 'react-native';
import { codegenNativeComponent, codegenNativeCommands } from 'react-native';

type PoseDetectionEvent = Readonly<{
  landmark: string;
}>;

export interface NativeProps extends ViewProps {
  onLandmark?: CodegenTypes.DirectEventHandler<PoseDetectionEvent> | null;
  sourceURL?: string;
  face?: CodegenTypes.WithDefault<boolean, true>;
  leftArm?: CodegenTypes.WithDefault<boolean, true>;
  rightArm?: CodegenTypes.WithDefault<boolean, true>;
  leftWrist?: CodegenTypes.WithDefault<boolean, true>;
  rightWrist?: CodegenTypes.WithDefault<boolean, true>;
  torso?: CodegenTypes.WithDefault<boolean, true>;
  leftLeg?: CodegenTypes.WithDefault<boolean, true>;
  rightLeg?: CodegenTypes.WithDefault<boolean, true>;
  leftAnkle?: CodegenTypes.WithDefault<boolean, true>;
  rightAnkle?: CodegenTypes.WithDefault<boolean, true>;
  height?: CodegenTypes.Int32;
  width?: CodegenTypes.Int32;
  poseStarted?: CodegenTypes.Int32;
  frameLimit?: CodegenTypes.Int32;
  hideSkeleton?: CodegenTypes.WithDefault<boolean, false>;
}

type NativeComponentType = HostComponent<NativeProps>;

interface NativeCommands {
  create: (
    viewRef: React.ElementRef<NativeComponentType>,
    viewId: CodegenTypes.Int32
  ) => void;
  switchCamera: (viewRef: React.ElementRef<NativeComponentType>) => void;
}

export const Commands: NativeCommands = codegenNativeCommands<NativeCommands>({
  supportedCommands: ['create', 'switchCamera'],
});

export default codegenNativeComponent<NativeProps>(
  'PoseDetection'
) as NativeComponentType;
