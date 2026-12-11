import { AbsoluteFill, Easing, Img, interpolate, OffthreadVideo, Sequence, spring, staticFile, useCurrentFrame, useVideoConfig } from 'remotion';

const FPS = 30;
const s = (sec: number) => Math.round(sec * FPS);

// Timeline (seconds): title 3 · four real-app clips 4.5 each · end card 4  = 25 s
const TITLE = s(3), CLIP = s(4.5), END = s(4);
export const TOTAL_FRAMES = TITLE + CLIP * 4 + END;

// Each clip is a slice of the screen recording made by record.mjs (see README).
const CLIPS = [
  { file: 'clips/reel.mp4', from: 1.0, caption: 'Research, as reels.', hue: '#7C5CFF' },
  { file: 'clips/reel.mp4', from: 9.0, caption: 'Hot on alphaXiv, trending, new.', hue: '#FF5C8A' },
  { file: 'clips/reel.mp4', from: 18.5, caption: 'Native Flutter animation — no video files.', hue: '#2EC4B6' },
  { file: 'clips/reel.mp4', from: 25.0, caption: 'Swipe up. Learn something. Repeat.', hue: '#FFB020' },
];

const font = "'Inter','Helvetica Neue',Arial,sans-serif";

const Backdrop: React.FC<{ hue: string }> = ({ hue }) => (
  <AbsoluteFill style={{ background: `radial-gradient(120% 70% at 50% 100%, ${hue}66 0%, transparent 60%), linear-gradient(180deg,#0B0B14,#14102B)` }} />
);

const Title: React.FC = () => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const pop = spring({ frame: f, fps, config: { damping: 12 } });
  const sub = interpolate(f, [18, 40], [0, 1], { extrapolateRight: 'clamp' });
  return (
    <AbsoluteFill style={{ justifyContent: 'center', alignItems: 'center', fontFamily: font, color: '#fff' }}>
      <Backdrop hue="#7C5CFF" />
      <Img src={staticFile('brand/icon.png')} style={{ position: 'relative', zIndex: 1, width: 260, height: 260, borderRadius: 60, marginBottom: 40, boxShadow: '0 30px 80px #000a' }} />
      <div style={{ fontSize: 190, fontWeight: 800, letterSpacing: '-0.04em', transform: `scale(${0.7 + 0.3 * pop})`, opacity: pop }}>
        Paper<span style={{ color: '#F43F5E' }}>Reels</span>
      </div>
      <div style={{ fontSize: 56, marginTop: 24, opacity: sub, transform: `translateY(${(1 - sub) * 30}px)`, color: '#cfc9ff' }}>
        Research papers, 30 seconds each.
      </div>
    </AbsoluteFill>
  );
};

const Phone: React.FC<{ file: string; from: number; hue: string; wide?: boolean }> = ({ file, from, hue, wide }) => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const enter = spring({ frame: f, fps, config: { damping: 14 } });
  const H0 = wide ? 940 : 0;
  const W = wide ? Math.round(H0 * 390 / 844) : 620, H = Math.round(W * 844 / 390), bez = wide ? 14 : 20;
  return (
    <div style={{
      position: 'absolute', left: ((wide ? 1920 : 1080) - W) / 2, top: wide ? 70 + (1 - enter) * 300 : 530 + (1 - enter) * 400, width: W, height: H, borderRadius: wide ? 64 : 96, padding: bez,
      background: '#101018', boxShadow: `0 0 0 4px #3a3a48, 0 60px 160px #000a, 0 0 200px ${hue}55`,
    }}>
      <div style={{ width: '100%', height: '100%', borderRadius: (wide ? 64 : 96) - bez, overflow: 'hidden', background: '#000' }}>
        <OffthreadVideo src={staticFile(file)} startFrom={s(from)} muted style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
      </div>
    </div>
  );
};

const ClipScene: React.FC<(typeof CLIPS)[number] & { wide?: boolean }> = ({ file, from, caption, hue, wide }) => {
  const f = useCurrentFrame();
  const cap = interpolate(f, [0, 14], [0, 1], { extrapolateRight: 'clamp', easing: Easing.out(Easing.cubic) });
  const out = interpolate(f, [CLIP - 8, CLIP], [1, 0], { extrapolateLeft: 'clamp' });
  return (
    <AbsoluteFill style={{ fontFamily: font, color: '#fff', opacity: out }}>
      <Backdrop hue={hue} />
      <div style={wide
        ? { position: 'absolute', top: 0, bottom: 0, left: 110, width: 600, display: 'flex', alignItems: 'center', fontSize: 84, fontWeight: 800, lineHeight: 1.08, letterSpacing: '-0.02em', opacity: cap, transform: `translateX(${(1 - cap) * -60}px)` }
        : { position: 'absolute', top: 150, left: 70, right: 70, textAlign: 'center', fontSize: 92, fontWeight: 800, lineHeight: 1.08, letterSpacing: '-0.02em', opacity: cap, transform: `translateY(${(1 - cap) * 40}px)` }}>
        {caption}
      </div>
      <Phone file={file} from={from} hue={hue} wide={wide} />
    </AbsoluteFill>
  );
};

const EndCard: React.FC = () => {
  const f = useCurrentFrame();
  const a = interpolate(f, [0, 20], [0, 1], { extrapolateRight: 'clamp' });
  return (
    <AbsoluteFill style={{ justifyContent: 'center', alignItems: 'center', fontFamily: font, color: '#fff', opacity: a }}>
      <Backdrop hue="#7C5CFF" />
      <Img src={staticFile('brand/icon.png')} style={{ position: 'relative', zIndex: 1, width: 260, height: 260, borderRadius: 60, marginBottom: 40, boxShadow: '0 30px 80px #000a' }} />
      <div style={{ position: 'relative', zIndex: 1, fontSize: 170, fontWeight: 800, letterSpacing: '-0.04em' }}>Paper<span style={{ color: '#F43F5E' }}>Reels</span></div>
      <div style={{ position: 'relative', zIndex: 1, fontSize: 64, marginTop: 30, color: '#cfc9ff' }}>Research, as reels.</div>
      <div style={{ position: 'relative', zIndex: 1, fontSize: 40, marginTop: 90, color: '#9d97c9' }}>Papers from arXiv, alphaXiv &amp; Hugging Face</div>
    </AbsoluteFill>
  );
};

export const Promo: React.FC<{ wide?: boolean }> = ({ wide }) => (
  <AbsoluteFill style={{ background: '#0B0B14' }}>
    <Sequence from={0} durationInFrames={TITLE}><Title /></Sequence>
    {CLIPS.map((c, i) => (
      <Sequence key={i} from={TITLE + i * CLIP} durationInFrames={CLIP}><ClipScene {...c} wide={wide} /></Sequence>
    ))}
    <Sequence from={TITLE + CLIP * 4} durationInFrames={END}><EndCard /></Sequence>
  </AbsoluteFill>
);

// 6-second silent loop of the app playing one reel, for a slide background (16:9).
export const LOOP_FRAMES = s(6);
export const Loop: React.FC = () => (
  <AbsoluteFill>
    <Backdrop hue="#7C5CFF" />
    <Phone file="clips/reel.mp4" from={1.0} hue="#7C5CFF" wide />
  </AbsoluteFill>
);

// App Store app preview: 886x1920, app footage only (no device frame), footage only. 20 s.
const PV = s(5);
export const PREVIEW_FRAMES = PV * 4;
const PCLIPS = CLIPS.map((c) => ({ ...c }));
const PreviewClip: React.FC<(typeof CLIPS)[number]> = ({ file, from }) => (
  <AbsoluteFill style={{ background: '#000' }}>
    <OffthreadVideo src={staticFile(file)} startFrom={s(from)} muted style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
  </AbsoluteFill>
);
export const Preview: React.FC = () => (
  <AbsoluteFill>
    {PCLIPS.map((c, i) => (<Sequence key={i} from={i * PV} durationInFrames={PV}><PreviewClip {...c} /></Sequence>))}
  </AbsoluteFill>
);
