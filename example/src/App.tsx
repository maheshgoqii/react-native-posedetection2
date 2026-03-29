import { useState, useRef } from 'react';
import {
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
  ScrollView,
} from 'react-native';
import {
  PoseDetectionView,
  type PoseDetectionViewRef,
  switchCamera,
} from 'react-native-posedetection';

const ToggleButton = ({
  label,
  active,
  onPress,
}: {
  label: string;
  active: boolean;
  onPress: () => void;
}) => (
  <TouchableOpacity
    style={[styles.button, active && styles.buttonActive]}
    onPress={onPress}
  >
    <Text style={[styles.buttonText, active && styles.buttonTextActive]}>
      {label}
    </Text>
  </TouchableOpacity>
);

const App = () => {
  // Body part visibility states
  const [face, setFace] = useState(true);
  const [arms, setArms] = useState(true);
  const [legs, setLegs] = useState(true);
  const [torso, setTorso] = useState(true);
  const [hideSkeleton, setHideSkeleton] = useState(false);
  const [isFrontCamera, setIsFrontCamera] = useState(true);

  // Detection result (for UI display)
  const [landmarkCount, setLandmarkCount] = useState(0);

  const poseDetectionRef = useRef<PoseDetectionViewRef>(null);

  const handleLandmark = (data: any) => {
    if (data.landmark) {
      try {
        const parsedData = JSON.parse(data.landmark);
        if (parsedData.landmarks) {
          setLandmarkCount(parsedData.landmarks.length);
        }
      } catch (e) {
        console.log('Error parsing landmarks', e);
      }
    }
  };

  const handleSwitchCamera = () => {
    switchCamera();
    setIsFrontCamera(!isFrontCamera);
  };

  return (
    <View style={styles.container}>
      <PoseDetectionView
        ref={poseDetectionRef}
        style={styles.poseView}
        onLandmark={handleLandmark}
        face={face}
        leftArm={arms}
        rightArm={arms}
        leftWrist={arms}
        rightWrist={arms}
        leftLeg={legs}
        rightLeg={legs}
        leftAnkle={legs}
        rightAnkle={legs}
        torso={torso}
        hideSkeleton={hideSkeleton}
      />

      {/* Footer Controls */}
      <View style={styles.overlayFooter}>
        <View style={styles.switchContainer}>
          <ToggleButton
            label="Switch Camera"
            active={!isFrontCamera}
            onPress={handleSwitchCamera}
          />
        </View>
        <ScrollView
          horizontal
          showsHorizontalScrollIndicator={false}
          contentContainerStyle={styles.scrollContent}
        >
          <ToggleButton
            label="Face"
            active={face}
            onPress={() => setFace(!face)}
          />
          <ToggleButton
            label="Arms"
            active={arms}
            onPress={() => setArms(!arms)}
          />
          <ToggleButton
            label="Legs"
            active={legs}
            onPress={() => setLegs(!legs)}
          />
          <ToggleButton
            label="Torso"
            active={torso}
            onPress={() => setTorso(!torso)}
          />
          <ToggleButton
            label="Skeleton"
            active={!hideSkeleton}
            onPress={() => setHideSkeleton(!hideSkeleton)}
          />
        </ScrollView>

        <View style={styles.statusRow}>
          <Text style={styles.statusText}>
            Processed Landmarks: {landmarkCount}
          </Text>
        </View>
      </View>
    </View>
  );
};

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#000',
  },
  poseView: {
    flex: 1,
  },
  overlayHeader: {
    position: 'absolute',
    top: 20,
    left: 20,
    right: 20,
  },
  glassCard: {
    backgroundColor: 'rgba(255, 255, 255, 0.15)',
    padding: 16,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(255, 255, 255, 0.2)',
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  title: {
    color: '#fff',
    fontSize: 20,
    fontWeight: '700',
    letterSpacing: 0.5,
  },
  badge: {
    backgroundColor: 'rgba(0, 255, 127, 0.2)',
    paddingHorizontal: 12,
    paddingVertical: 6,
    borderRadius: 12,
    flexDirection: 'row',
    alignItems: 'center',
  },
  badgeText: {
    color: '#00FF7F',
    fontSize: 12,
    fontWeight: 'bold',
  },
  pulse: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: '#00FF7F',
    marginRight: 6,
  },
  overlayFooter: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    paddingBottom: 40,
    paddingTop: 20,
    backgroundColor: 'rgba(0,0,0,0.5)',
  },
  switchContainer: {
    width: 200,
    alignSelf: 'center',
    marginBottom: 10,
  },
  scrollContent: {
    paddingHorizontal: 20,
    gap: 12,
  },
  button: {
    paddingHorizontal: 20,
    paddingVertical: 12,
    borderRadius: 25,
    backgroundColor: 'rgba(255,255,255,0.1)',
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.2)',
  },
  buttonActive: {
    backgroundColor: '#6366f1',
    borderColor: '#818cf8',
  },
  buttonText: {
    color: 'rgba(255,255,255,0.7)',
    fontWeight: '600',
    fontSize: 14,
  },
  buttonTextActive: {
    color: '#fff',
  },
  statusRow: {
    marginTop: 20,
    alignItems: 'center',
  },
  statusText: {
    color: 'rgba(255,255,255,0.5)',
    fontSize: 12,
    fontWeight: '500',
  },
});

export default App;
