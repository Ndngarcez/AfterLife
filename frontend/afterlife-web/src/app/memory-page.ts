import { Component, DestroyRef, inject, signal } from '@angular/core';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { catchError, of, switchMap, timeout } from 'rxjs';
import { DemoMemory } from './demo-memories';
import { isDemoMemory } from './demo-contract';

@Component({
  selector: 'app-memory-page',
  imports: [RouterLink],
  template: `
    <main>
      <a routerLink="/" fragment="demo">← Voltar às memórias</a>
      <p class="label">AFTERLIFE · DEMONSTRAÇÃO FICTÍCIA</p>
      @if (memory(); as story) {
        <article>
          <p>{{ story.category }} · {{ story.year }}</p>
          <h1>{{ story.title }}</h1>
          <p class="narrator">Relato de {{ story.narrator }} · personagem fictícia</p>
          <p>{{ story.text }}</p>
          @for (paragraph of story.paragraphs; track $index) { <p>{{ paragraph }}</p> }
          <aside>Texto criado para a demonstração, recebido da API. Não corresponde a um testemunho real nem está acompanhado de documentos históricos.</aside>
        </article>
      } @else {
        <h1>{{ heading() }}</h1>
        <p role="status">{{ message() }}</p>
      }
    </main>
  `,
  styles: `
    main { max-width: 720px; margin: auto; padding: 48px 24px 80px; }
    a { color: #294e3e; }
    .label { font-size: 11px; letter-spacing: 2px; margin-top: 48px; }
    h1 { font: normal clamp(32px, 5vw, 48px)/1.2 Georgia, serif; color: #273e31; }
    p { line-height: 1.9; }
    .narrator { border-bottom: 1px solid #c6cebb; padding-bottom: 24px; }
    aside { padding: 24px; background: #e9eddf; font-size: 13px; line-height: 1.8; margin-top: 36px; }
  `,
})
export class MemoryPage {
  private readonly http = inject(HttpClient);
  readonly memory = signal<DemoMemory | null>(null);
  readonly heading = signal('A carregar a memória…');
  readonly message = signal('A contactar o servidor local.');

  constructor() {
    inject(ActivatedRoute).paramMap.pipe(
      switchMap(params => {
        this.memory.set(null);
        this.heading.set('A carregar a memória…');
        this.message.set('A contactar o servidor local.');
        const id = params.get('id') ?? '';
        if (!/^[1-9]\d*$/.test(id) || !Number.isSafeInteger(Number(id))) {
          this.notFound();
          return of(null);
        }
        return this.http.get<unknown>(`/api/demo/memories/${id}`).pipe(
          timeout(5000),
          catchError((error: unknown) => {
            if (error instanceof HttpErrorResponse && error.status === 404) this.notFound();
            else {
              this.heading.set('Não foi possível carregar a memória');
              this.message.set('Verifica se o servidor local está ligado e atualiza esta página. Podes também voltar aos exemplos da demonstração.');
            }
            return of(null);
          }),
        );
      }),
      takeUntilDestroyed(inject(DestroyRef)),
    ).subscribe(data => {
      if (data === null) return;
      if (isDemoMemory(data)) this.memory.set(data);
      else {
        this.heading.set('Não foi possível apresentar a memória');
        this.message.set('O servidor devolveu uma resposta inesperada. Volta à demonstração para explorar os exemplos.');
      }
    });
  }

  private notFound(): void {
    this.heading.set('Memória não encontrada');
    this.message.set('Esta memória de exemplo não existe. Volta à demonstração para escolher outra história.');
  }
}
