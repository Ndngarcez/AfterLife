import { Injectable, signal } from '@angular/core';
import type { DemoPersonId } from './demo-memories';

// Navigation state only: cleared on reload, never stored or sent to the server.
@Injectable({ providedIn: 'root' })
export class ExplorerState {
  readonly selectedFilter = signal<string>('Todas');
  readonly searchQuery = signal('');
  readonly selectedPersonId = signal<DemoPersonId | null>(null);
  readonly timelineView = signal(false);
  readonly newestFirst = signal(false);
}
