import { Component, DestroyRef, computed, effect, inject, signal } from '@angular/core';
import { Title } from '@angular/platform-browser';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { catchError, combineLatest, of, startWith, Subject, switchMap, timeout } from 'rxjs';
import { DemoMemory } from './demo-memories';
import { isDemoMemory, isDemoMemoryList } from './demo-contract';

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
          @if (position() >= 0) {
            <p class="reading-position">Memória {{ position() + 1 }} de {{ sequence().length }} · Ordem cronológica</p>
            <nav aria-label="Navegar entre memórias">
              @if (previous(); as item) {
                <a [routerLink]="['/memorias', item.id]"><span>← Memória anterior</span><strong>{{ item.title }}</strong></a>
              }
              @if (next(); as item) {
                <a [routerLink]="['/memorias', item.id]"><span>Memória seguinte →</span><strong>{{ item.title }}</strong></a>
              }
            </nav>
          }
        </article>
      } @else {
        <h1>{{ heading() }}</h1>
        <p role="status">{{ message() }}</p>
        @if (canRetry()) {
          <button type="button" (click)="retry()">Tentar novamente</button>
        }
      }
    </main>
  `,
  styles: `
    main { max-width: 720px; margin: auto; padding: 48px 24px 80px; }
    a { color: #294e3e; }
    button { font: inherit; background: #294e3e; color: white; border: 0; border-radius: 4px; padding: 14px 20px; cursor: pointer; }
    .label { font-size: 11px; letter-spacing: 2px; margin-top: 48px; }
    h1 { font: normal clamp(32px, 5vw, 48px)/1.2 Georgia, serif; color: #273e31; }
    p { line-height: 1.9; }
    .narrator { border-bottom: 1px solid #c6cebb; padding-bottom: 24px; }
    aside { padding: 24px; background: #e9eddf; font-size: 13px; line-height: 1.8; margin-top: 36px; }
    .reading-position { font-size: 13px; margin-top: 32px; }
    nav { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 240px), 1fr)); gap: 16px; }
    nav a { padding: 20px; border: 1px solid #89967e; border-radius: 6px; text-decoration: none; }
    nav a:hover { background: #e9eddf; }
    nav span { display: block; font-size: 12px; margin-bottom: 10px; }
    nav strong { font: normal 20px/1.5 Georgia, serif; }
  `,
})
export class MemoryPage {
  private readonly http = inject(HttpClient);
  private readonly pageTitle = inject(Title);
  private readonly retries = new Subject<void>();
  readonly canRetry = signal(false);
  readonly memory = signal<DemoMemory | null>(null);
  readonly sequence = signal<DemoMemory[]>([]);
  readonly position = computed(() => this.sequence().findIndex(item => item.id === this.memory()?.id));
  readonly previous = computed(() => this.position() > 0 ? this.sequence()[this.position() - 1] : undefined);
  readonly next = computed(() => this.position() >= 0 ? this.sequence()[this.position() + 1] : undefined);
  readonly heading = signal('A carregar a memória…');
  readonly message = signal('A contactar o servidor local.');

  constructor() {
    effect(() => {
      this.pageTitle.setTitle(`${this.memory()?.title ?? this.heading()} — AfterLife`);
    });
    this.retries.pipe(
      startWith(undefined),
      switchMap(() => this.http.get<unknown>('/api/demo/memories').pipe(timeout(5000), catchError(() => of(null)))),
      takeUntilDestroyed(inject(DestroyRef)),
    ).subscribe({
      next: data => {
        if (isDemoMemoryList(data)) this.sequence.set([...data].sort((a, b) => Number(a.year) - Number(b.year) || a.id - b.id));
      },
      error: () => { /* Reading remains available if only the index request fails. */ },
    });
    combineLatest([inject(ActivatedRoute).paramMap, this.retries.pipe(startWith(undefined))]).pipe(
      switchMap(([params]) => {
        this.canRetry.set(false);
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
              this.message.set('Verifica se o servidor local está ligado e tenta novamente. Podes também voltar aos exemplos da demonstração.');
              this.canRetry.set(true);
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
        this.canRetry.set(true);
      }
    });
  }

  retry(): void {
    if (this.canRetry()) this.retries.next();
  }

  private notFound(): void {
    this.heading.set('Memória não encontrada');
    this.message.set('Esta memória de exemplo não existe. Volta à demonstração para escolher outra história.');
  }
}
