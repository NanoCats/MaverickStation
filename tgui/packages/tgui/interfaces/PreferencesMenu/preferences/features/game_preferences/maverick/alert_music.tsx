import { type Feature, FeatureSliderInput } from '../../base';

export const maverick_sound_alert_music: Feature<number> = {
  name: 'Alert music volume',
  category: 'SOUND',
  description: `
    Music that plays while an antagonist is loud, and the wanted level music.
  `,
  component: FeatureSliderInput,
};
