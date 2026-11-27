import React from 'react';
import {SafeAreaProvider} from 'react-native-safe-area-context';
import * as ImagePicker from 'expo-image-picker';
import {Chat, Photo} from './Chat';

async function pickPhoto(): Promise<Photo | null> {
  const result = await ImagePicker.launchImageLibraryAsync({mediaTypes: ['images'], quality: 0.9});
  const asset = result.canceled ? undefined : result.assets[0];
  if (!asset) return null;
  return {uri: asset.uri, width: asset.width, height: asset.height};
}

export default function App() {
  return (
    <SafeAreaProvider>
      <Chat pickPhoto={pickPhoto} />
    </SafeAreaProvider>
  );
}
