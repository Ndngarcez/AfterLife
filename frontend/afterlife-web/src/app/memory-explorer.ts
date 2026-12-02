import { Component, computed, signal } from '@angular/core';
import { DEMO_MEMORIES } from './demo-memories';

@Component({
  selector: 'app-memory-explorer',
  styleUrl: './memory-explorer.css',
  templateUrl: './memory-explorer.html',
})
export class MemoryExplorer {
  readonly filters = ['Todas', 'Histórias', 'Tradições', 'Lugares'] as const;
  readonly selectedFilter = signal<string>('Todas');
  readonly searchQuery = signal('');
  readonly timelineView = signal(false);
  readonly newestFirst = signal(false);
  readonly memories = DEMO_MEMORIES;
  readonly visibleMemories = computed(() => {
    const query = this.normalize(this.searchQuery().trim());
    return this.memories.filter(memory =>
      (this.selectedFilter() === 'Todas' || memory.category === this.selectedFilter()) &&
      this.normalize(`${memory.title} ${memory.person} ${memory.narrator} ${memory.text} ${memory.paragraphs.join(' ')} ${memory.year}`).includes(query))
      .sort((a, b) => (Number(a.year) - Number(b.year)) * (this.newestFirst() ? -1 : 1));
  });

  resetSearch(): void {
    this.searchQuery.set('');
    this.selectedFilter.set('Todas');
  }

  private normalize(value: string): string {
    return value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLocaleLowerCase('pt-PT');
  }
}
