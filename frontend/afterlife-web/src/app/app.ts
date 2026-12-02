import { Component, computed, signal } from '@angular/core';
import { RouterOutlet } from '@angular/router';
import { DEMO_MEMORIES } from './demo-memories';

@Component({
  imports: [RouterOutlet],
  selector: 'app-root',
  styleUrl: './app.css',
  templateUrl: './app.html',
})
export class App {
  readonly filters = ['Todas', 'Histórias', 'Tradições', 'Lugares'] as const;
  readonly selectedFilter = signal<string>('Todas');
  readonly searchQuery = signal('');
  readonly memories = DEMO_MEMORIES;
  readonly visibleMemories = computed(() => {
    const query = this.normalize(this.searchQuery().trim());
    return this.memories.filter(memory =>
      (this.selectedFilter() === 'Todas' || memory.category === this.selectedFilter()) &&
      this.normalize(`${memory.title} ${memory.person} ${memory.narrator} ${memory.text} ${memory.paragraphs.join(' ')} ${memory.year}`).includes(query));
  });

  resetSearch(): void {
    this.searchQuery.set('');
    this.selectedFilter.set('Todas');
  }

  private normalize(value: string): string {
    return value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLocaleLowerCase('pt-PT');
  }
}
