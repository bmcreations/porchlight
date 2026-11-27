// Shared by react-native/ and expo/: keep the two copies identical.
import React, {useEffect, useRef, useState} from 'react';
import {
  FlatList,
  Image,
  Keyboard,
  KeyboardAvoidingView,
  Platform,
  Pressable,
  StatusBar,
  StyleSheet,
  Text,
  TextInput,
  View,
  useColorScheme,
} from 'react-native';
import {useSafeAreaInsets} from 'react-native-safe-area-context';

export type Photo = {uri: string; width: number; height: number};

type Message = {id: number; mine: boolean; text: string; photo?: Photo};

const light = {
  background: '#FFFFFF',
  bar: '#F9F9F9',
  theirs: '#F2F2F7',
  accent: '#007AFF',
  text: '#000000',
  secondary: '#8A8A8E',
  separator: '#C6C6C8',
  sendDisabled: '#C7C7CC',
  avatar: 'linear-gradient(#FF9500, #FF2D55)',
};

const dark: typeof light = {
  background: '#000000',
  bar: '#161618',
  theirs: '#1C1C1E',
  accent: '#0A84FF',
  text: '#FFFFFF',
  secondary: '#8D8D93',
  separator: '#38383A',
  sendDisabled: '#3A3A3C',
  avatar: 'linear-gradient(#FF9F0A, #FF375F)',
};

const seed: Message[] = [
  {id: 1, mine: false, text: 'Are you back from the coast yet?'},
  {id: 2, mine: true, text: 'Just got in. The light on the last morning was unreal.'},
  {id: 3, mine: false, text: 'Send one! I want to see it.'},
];

function useKeyboardShown() {
  const [shown, setShown] = useState(false);
  useEffect(() => {
    const ios = Platform.OS === 'ios';
    const show = Keyboard.addListener(ios ? 'keyboardWillShow' : 'keyboardDidShow', () => setShown(true));
    const hide = Keyboard.addListener(ios ? 'keyboardWillHide' : 'keyboardDidHide', () => setShown(false));
    return () => {
      show.remove();
      hide.remove();
    };
  }, []);
  return shown;
}

export function Chat({pickPhoto}: {pickPhoto: () => Promise<Photo | null>}) {
  const p = useColorScheme() === 'dark' ? dark : light;
  const insets = useSafeAreaInsets();
  const keyboard = useKeyboardShown();
  const [messages, setMessages] = useState(seed);
  const [draft, setDraft] = useState('');
  const list = useRef<FlatList<Message>>(null);
  const nextId = useRef(seed.length + 1);

  const append = (m: Omit<Message, 'id'>) =>
    setMessages(ms => [...ms, {...m, id: nextId.current++}]);

  const send = () => {
    const text = draft.trim();
    if (!text) return;
    setDraft('');
    append({mine: true, text});
  };

  const photo = async () => {
    const picked = await pickPhoto();
    if (picked) append({mine: true, text: '', photo: picked});
  };

  const canSend = draft.trim().length > 0;

  return (
    <KeyboardAvoidingView style={[styles.fill, {backgroundColor: p.background}]} behavior="padding">
      <StatusBar barStyle={p === dark ? 'light-content' : 'dark-content'} />
      <View style={[styles.header, {backgroundColor: p.bar, paddingTop: insets.top + 10}]}>
        <View style={[styles.avatar, {backgroundImage: p.avatar}]}>
          <Text style={[styles.headline, styles.white]}>S</Text>
        </View>
        <View style={styles.titles}>
          <Text style={[styles.headline, {color: p.text}]}>Sam</Text>
          <Text style={[styles.caption, {color: p.secondary}]}>Porchlight</Text>
        </View>
      </View>
      <FlatList
        ref={list}
        style={styles.fill}
        data={messages}
        keyExtractor={m => String(m.id)}
        contentContainerStyle={styles.list}
        keyboardDismissMode="interactive"
        onContentSizeChange={() => list.current?.scrollToEnd({animated: true})}
        ListHeaderComponent={<Text style={[styles.caption, styles.today, {color: p.secondary}]}>Today</Text>}
        renderItem={({item}) => <Bubble m={item} p={p} />}
      />
      <View
        style={[
          styles.composer,
          {backgroundColor: p.bar, paddingBottom: 8 + (keyboard ? 0 : insets.bottom)},
        ]}>
        <RoundButton label="Photo library" color={p.secondary} onPress={photo}>
          <View style={styles.plusH} />
          <View style={styles.plusV} />
        </RoundButton>
        <View style={[styles.field, {borderColor: p.separator}]}>
          <TextInput
            style={[styles.body, styles.input, {color: p.text}]}
            value={draft}
            onChangeText={setDraft}
            placeholder="Message"
            placeholderTextColor={p.secondary}
            selectionColor={p.accent}
            multiline
          />
        </View>
        <RoundButton label="Send" color={canSend ? p.accent : p.sendDisabled} onPress={canSend ? send : undefined}>
          <View style={styles.arrowStem} />
          <View style={styles.arrowHead} />
        </RoundButton>
      </View>
    </KeyboardAvoidingView>
  );
}

function Bubble({m, p}: {m: Message; p: typeof light}) {
  const gutter = m.mine ? styles.mine : styles.theirs;
  if (m.photo) {
    const ratio = Math.min(m.photo.height / Math.max(m.photo.width, 1), 1.4);
    return (
      <Image
        source={{uri: m.photo.uri}}
        style={[gutter, styles.photo, {height: 220 * ratio}]}
        accessible
        accessibilityLabel="Photo"
      />
    );
  }
  return (
    <View style={[gutter, styles.bubble, {backgroundColor: m.mine ? p.accent : p.theirs}]}>
      <Text style={[styles.body, {color: m.mine ? '#FFFFFF' : p.text}]}>{m.text}</Text>
    </View>
  );
}

function RoundButton({
  label,
  color,
  onPress,
  children,
}: {
  label: string;
  color: string;
  onPress?: () => void;
  children: React.ReactNode;
}) {
  return (
    <Pressable
      style={[styles.round, {backgroundColor: color}]}
      onPress={onPress}
      disabled={!onPress}
      accessibilityRole="button"
      accessibilityLabel={label}
      accessibilityState={{disabled: !onPress}}>
      {children}
    </Pressable>
  );
}

const styles = StyleSheet.create({
  fill: {flex: 1},
  white: {color: '#FFFFFF'},
  body: {fontSize: 17},
  headline: {fontSize: 17, fontWeight: '600'},
  caption: {fontSize: 12},
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 10,
    paddingHorizontal: 16,
    paddingBottom: 10,
  },
  avatar: {width: 36, height: 36, borderRadius: 18, alignItems: 'center', justifyContent: 'center'},
  titles: {gap: 1},
  list: {paddingHorizontal: 12, paddingBottom: 8, gap: 8},
  today: {textAlign: 'center', marginTop: 12},
  mine: {alignSelf: 'flex-end', marginLeft: 60},
  theirs: {alignSelf: 'flex-start', marginRight: 60},
  bubble: {borderRadius: 18, paddingHorizontal: 14, paddingVertical: 9},
  photo: {width: 220, borderRadius: 18},
  composer: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    gap: 8,
    paddingHorizontal: 12,
    paddingTop: 8,
  },
  field: {
    flex: 1,
    minHeight: 36,
    maxHeight: 160,
    borderWidth: StyleSheet.hairlineWidth * 2,
    borderRadius: 18,
    paddingHorizontal: 10,
    justifyContent: 'center',
  },
  input: {paddingTop: 7, paddingBottom: 7, paddingHorizontal: 0, margin: 0, textAlignVertical: 'center'},
  round: {
    width: 32,
    height: 32,
    borderRadius: 16,
    marginBottom: 2,
    alignItems: 'center',
    justifyContent: 'center',
  },
  plusH: {position: 'absolute', width: 14, height: 2.4, borderRadius: 1.2, backgroundColor: '#FFFFFF'},
  plusV: {position: 'absolute', width: 2.4, height: 14, borderRadius: 1.2, backgroundColor: '#FFFFFF'},
  arrowStem: {position: 'absolute', top: 9, width: 2.4, height: 14, borderRadius: 1.2, backgroundColor: '#FFFFFF'},
  arrowHead: {
    position: 'absolute',
    top: 10,
    width: 9,
    height: 9,
    borderTopWidth: 2.4,
    borderLeftWidth: 2.4,
    borderColor: '#FFFFFF',
    transform: [{rotate: '45deg'}],
  },
});
