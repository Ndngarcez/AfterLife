import { Component, DestroyRef, inject, signal } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { timeout } from 'rxjs';

@Component({
  selector: 'app-server-status',
  template: `
    <details>
      <summary>Ligação ao servidor local</summary>
      <p>Esta verificação confirma apenas se o servidor responde. As memórias
        desta demonstração continuam no navegador; ainda não são guardadas numa base de dados.</p>
      <button type="button" [disabled]="state() === 'checking'" (click)="check()">
        {{ state() === 'checking' ? 'A verificar…' : 'Verificar ligação' }}
      </button>
      <p role="status" aria-live="polite">{{ message() }}</p>
    </details>
  `,
  styles: `
    :host { display: block; margin-top: 20px; }
    summary { cursor: pointer; color: #294e3e; }
    p { line-height: 1.7; max-width: 720px; }
    button { font: inherit; padding: 11px 16px; background: #294e3e; color: white; border: 0; border-radius: 4px; cursor: pointer; }
    button:disabled { opacity: .7; cursor: wait; }
  `,
})
export class ServerStatus {
  private readonly http = inject(HttpClient);
  private readonly destroyRef = inject(DestroyRef);
  readonly state = signal<'idle' | 'checking' | 'online' | 'offline' | 'unexpected'>('idle');
  readonly message = signal('A ligação ainda não foi verificada.');

  check(): void {
    if (this.state() === 'checking') return;
    this.state.set('checking');
    this.message.set('A contactar o servidor local…');
    this.http.get<unknown>('/api/health').pipe(
      timeout(5000),
      takeUntilDestroyed(this.destroyRef),
    ).subscribe({
      next: response => {
        if (typeof response === 'object' && response !== null &&
          'status' in response && response.status === 'ok' &&
          'service' in response && response.service === 'AfterLife.Api') {
          this.state.set('online');
          this.message.set('O servidor AfterLife respondeu à última verificação.');
        } else {
          this.state.set('unexpected');
          this.message.set('O servidor respondeu, mas a resposta não é a esperada. Podes tentar novamente.');
        }
      },
      error: () => {
        this.state.set('offline');
        this.message.set('Não foi possível contactar o servidor. A demonstração continua disponível; podes verificar novamente quando o servidor estiver ligado.');
      },
    });
  }
}
