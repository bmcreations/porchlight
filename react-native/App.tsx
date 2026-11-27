import React from 'react';
import {SafeAreaProvider} from 'react-native-safe-area-context';
import {launchImageLibrary} from 'react-native-image-picker';
import {Chat, Photo} from './Chat';

async function pickPhoto(): Promise<Photo | null> {
  const result = await launchImageLibrary({mediaType: 'photo', selectionLimit: 1, maxWidth: 1080});
  const asset = result.assets?.[0];
  if (!asset?.uri) return null;
  return {uri: asset.uri, width: asset.width ?? 1, height: asset.height ?? 1};
}

export default function App() {
  return (
    <SafeAreaProvider>
      <Chat pickPhoto={pickPhoto} />
    </SafeAreaProvider>
  );
}
