/* eslint-disable prettier/prettier */
import { useEffect, useRef, useImperativeHandle, forwardRef } from 'react';
import {
    Platform,
    type ViewStyle,
    findNodeHandle,
    View,
    PixelRatio,
    Dimensions,
    StyleSheet,
} from 'react-native';
import PoseDetectionNativeComponent, {
    Commands,
} from './PosedetectionViewNativeComponent';

const { width: deviceWidth, height: deviceHeight } = Dimensions.get('window');

const isAndroid = Platform.OS === 'android';

export type PoseDetectionViewRef = {
    switchCamera: () => void;
};

let globalPoseDetectionRef: PoseDetectionViewRef | null = null;

export const switchCamera = () => {
    if (globalPoseDetectionRef) {
        globalPoseDetectionRef.switchCamera();
    }
};

type PoseDetectionViewProps = {
    onLandmark?: (data: any) => void;
    sourceURL?: string;
    face?: boolean;
    leftArm?: boolean;
    rightArm?: boolean;
    leftWrist?: boolean;
    rightWrist?: boolean;
    torso?: boolean;
    leftLeg?: boolean;
    rightLeg?: boolean;
    leftAnkle?: boolean;
    rightAnkle?: boolean;
    height?: number;
    width?: number;
    poseStarted?: number;
    frameLimit?: number;
    hideSkeleton?: boolean;
    style?: ViewStyle;
};

const PoseDetectionView = forwardRef<
    PoseDetectionViewRef,
    PoseDetectionViewProps
>((props, ref) => {
    const {
        onLandmark,
        sourceURL,
        height = deviceHeight,
        width = deviceWidth,
        face = true,
        rightArm = true,
        leftArm = true,
        leftWrist = true,
        rightWrist = true,
        torso = true,
        leftLeg = true,
        rightLeg = true,
        leftAnkle = true,
        rightAnkle = true,
        frameLimit = 20,
        poseStarted = 0,
        hideSkeleton = false,
        style,
    } = props;

    const nativeRef = useRef<any>(null);

    useImperativeHandle(ref, () => ({
        switchCamera: () => {
            if (nativeRef.current) {
                Commands.switchCamera(nativeRef.current);
            }
        },
    }));

    // Register the global reference
    useEffect(() => {
        globalPoseDetectionRef = {
            switchCamera: () => {
                if (nativeRef.current) {
                    Commands.switchCamera(nativeRef.current);
                }
            },
        };
        return () => {
            globalPoseDetectionRef = null;
        };
    }, []);

    useEffect(() => {
        if (!isAndroid) return;

        const interval = setInterval(() => {
            if (nativeRef.current) {
                const viewId = findNodeHandle(nativeRef.current);
                if (viewId) {
                    Commands.create(nativeRef.current, viewId);
                    clearInterval(interval);
                }
            }
        }, 50);

        return () => clearInterval(interval);
    }, []);

    const handleLandmark = (e: any) => {
        if (onLandmark) {
            onLandmark(e.nativeEvent);
        }
    };

    return (
        <View
            style={[
                style,
                styles.container,
                {
                    height: height,
                    width: width,
                },
            ]}
        >
            <PoseDetectionNativeComponent
                ref={nativeRef}
                style={styles.nativeComponent}
                sourceURL={sourceURL}
                height={
                    isAndroid
                        ? Math.round(PixelRatio.getPixelSizeForLayoutSize(height))
                        : Math.round(height)
                }
                width={
                    isAndroid
                        ? Math.round(PixelRatio.getPixelSizeForLayoutSize(width))
                        : Math.round(width)
                }
                onLandmark={handleLandmark}
                face={face}
                leftArm={leftArm}
                rightArm={rightArm}
                leftWrist={leftWrist}
                rightWrist={rightWrist}
                torso={torso}
                leftLeg={leftLeg}
                rightLeg={rightLeg}
                leftAnkle={leftAnkle}
                rightAnkle={rightAnkle}
                frameLimit={frameLimit}
                poseStarted={poseStarted}
                hideSkeleton={hideSkeleton}
            />
        </View>
    );
});

const styles = StyleSheet.create({
    container: {
        zIndex: 0,
    },
    nativeComponent: {
        flex: 1,
    },
});

export { PoseDetectionView };
