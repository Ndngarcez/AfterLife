import type { CanDeactivateFn } from '@angular/router';
import type { PrivateMessage } from './private-message';

export const leavePrivateMessage: CanDeactivateFn<PrivateMessage> = component => component.canLeave();
