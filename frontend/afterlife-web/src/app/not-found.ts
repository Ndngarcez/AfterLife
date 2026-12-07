import { Component } from '@angular/core';
import { RouterLink } from '@angular/router';

@Component({
  selector: 'app-not-found',
  imports: [RouterLink],
  template: `
    <main>
      <a routerLink="/">Memorlace — início</a>
      <p class="label">PÁGINA NÃO ENCONTRADA · 404</p>
      <h1>Este caminho ainda não tem uma história.</h1>
      <p>O endereço pode estar incompleto ou a página pode já não existir.
        Podes voltar ao início ou explorar as memórias da nossa demonstração.</p>
      <a class="action" routerLink="/" fragment="demo">Explorar as memórias</a>
      <p class="note">Os relatos da demonstração são inteiramente fictícios.</p>
    </main>
  `,
  styles: `
    main { max-width: 760px; margin: auto; padding: 48px 24px 80px; }
    a { color: #294e3e; }
    .label { font-size: 11px; letter-spacing: 2px; margin-top: 72px; }
    h1 { font: normal clamp(32px, 5vw, 48px)/1.2 Georgia, serif; color: #273e31; }
    p { line-height: 1.9; }
    .action { display: inline-block; background: #294e3e; color: white; border-radius: 4px; padding: 16px 24px; margin-top: 20px; text-decoration: none; }
    .action:hover { background: #203d30; }
    .note { font-size: 13px; margin-top: 32px; }
  `,
})
export class NotFound {}
