import { Component, computed, signal } from '@angular/core';
import { RouterOutlet } from '@angular/router';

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
  readonly memories = [
    { id: 1, category: 'Histórias', year: '1968', title: 'A primeira bicicleta', person: 'António · avô', text: 'António recordava as tardes em que aprendeu a andar de bicicleta, com o irmão a correr ao seu lado pelas ruas da aldeia.' },
    { id: 2, category: 'Tradições', year: '1985', title: 'Domingos à volta da mesa', person: 'Leonor · avó', text: 'Na cozinha de Leonor, o pão chegava à mesa ainda quente. Cada domingo era uma oportunidade para reunir a família e ouvir uma nova história.' },
    { id: 3, category: 'Lugares', year: '2002', title: 'O jardim da nossa infância', person: 'Clara · neta', text: 'Clara lembra-se de plantar uma pequena oliveira com o avô. Anos depois, a sombra daquela árvore continuava a ser o lugar preferido para conversar.' },
  ];
  readonly visibleMemories = computed(() => {
    const query = this.normalize(this.searchQuery().trim());
    return this.memories.filter(memory =>
      (this.selectedFilter() === 'Todas' || memory.category === this.selectedFilter()) &&
      this.normalize(`${memory.title} ${memory.person} ${memory.text} ${memory.year}`).includes(query));
  });

  resetSearch(): void {
    this.searchQuery.set('');
    this.selectedFilter.set('Todas');
  }

  private normalize(value: string): string {
    return value.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLocaleLowerCase('pt-PT');
  }
}
