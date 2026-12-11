import { Composition } from 'remotion';
import { Loop, LOOP_FRAMES, Preview, PREVIEW_FRAMES, Promo, TOTAL_FRAMES } from './Promo';

export const Root = () => (
  <>
  <Composition id="Promo" component={Promo} durationInFrames={TOTAL_FRAMES} fps={30} width={1080} height={1920} />
  <Composition id="Promo16x9" component={Promo} defaultProps={{ wide: true }} durationInFrames={TOTAL_FRAMES} fps={30} width={1920} height={1080} />
  <Composition id="Loop" component={Loop} durationInFrames={LOOP_FRAMES} fps={30} width={1920} height={1080} />
  <Composition id="Preview" component={Preview} durationInFrames={PREVIEW_FRAMES} fps={30} width={886} height={1920} />
  </>
);
