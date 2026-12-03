import { Component, computed, signal, inject, DestroyRef } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { timeout } from 'rxjs';
import { DEMO_MEMORIES, DEMO_PEOPLE, DemoPersonId, DemoMemory } from './demo-memories';

@Component({
  selector: 'app-memory-explorer',
  styleUrl: './memory-explorer.css',
  templateUrl: './memory-explorer.html',
})
export class MemoryExplorer {
  private readonly http = inject(HttpClient);
  private readonly destroyRef = inject(DestroyRef);
  readonly loading = signal(false);
  readonly sourceMessage = signal('A mostrar os exemplos incluídos no site.');
  readonly filters = ['Todas', 'Histórias', 'Tradições', 'Lugares'] as const;
  readonly selectedFilter = signal<string>('Todas');
  readonly searchQuery = signal('');
  readonly people = DEMO_PEOPLE;
  readonly selectedPersonId = signal<DemoPersonId | null>(null);
  readonly selectedPerson = computed(() => this.people.find(person => person.id === this.selectedPersonId()));
  readonly timelineView = signal(false);
  readonly newestFirst = signal(false);
  readonly memories = signal<readonly DemoMemory[]>(DEMO_MEMORIES);
  readonly visibleMemories = computed(() => {
    const query = this.normalize(this.searchQuery().trim());
    return this.memories().filter(memory =>
      (this.selectedPersonId() === null || memory.narratorId === this.selectedPersonId()) &&
      (this.selectedFilter() === 'Todas' || memory.category === this.selectedFilter()) &&
      this.normalize(`${memory.title} ${memory.person} ${memory.narrator} ${memory.text} ${memory.paragraphs.join(' ')} ${memory.year}`).includes(query))
      .sort((a, b) => (Number(a.year) - Number(b.year)) * (this.newestFirst() ? -1 : 1));
  });

  loadFromServer(): void {
    if (this.loading()) return;
    this.loading.set(true);
    this.sourceMessage.set('A carregar os exemplos do servidor…');
    this.http.get<unknown>('/api/demo/memories').pipe(timeout(5000), takeUntilDestroyed(this.destroyRef)).subscribe({
      next: data => {
        this.loading.set(false);
        if (!Array.isArray(data) || !data.every(isDemoMemory) || new Set(data.map(item => item.id)).size !== data.length) {
          this.sourceMessage.set('A resposta do servidor não é válida. Mantivemos os exemplos anteriores.');
          return;
        }
        this.memories.set(data);
        this.sourceMessage.set('Exemplos fictícios carregados do servidor. Não são dados guardados no MySQL.');
      },
      error: () => {
        this.loading.set(false);
        this.sourceMessage.set('Não foi possível carregar do servidor. Mantivemos os exemplos anteriores; podes tentar novamente.');
      },
    });
  }

  resetSearch(): void {
    this.searchQuery.set('');
    this.selectedFilter.set('Todas');
    this.selectedPersonId.set(null);
  }

  private normalize(value: string): string {
    return value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLocaleLowerCase('pt-PT');
  }
}

function isDemoMemory(value: unknown): value is DemoMemory {
  if (typeof value !== 'object' || value === null) return false;
  const item = value as Record<string, unknown>;
  return Number.isSafeInteger(item['id']) && Number(item['id']) > 0 &&
    DEMO_PEOPLE.some(person => person.id === item['narratorId']) &&
    ['Histórias', 'Tradições', 'Lugares'].includes(String(item['category'])) &&
    ['title', 'person', 'narrator', 'text', 'year'].every(key => typeof item[key] === 'string') &&
    /^\d{4}$/.test(String(item['year'])) && Array.isArray(item['paragraphs']) &&
    item['paragraphs'].every(paragraph => typeof paragraph === 'string');
}
