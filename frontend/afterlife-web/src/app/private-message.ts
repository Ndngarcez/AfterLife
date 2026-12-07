import { Component, HostListener, computed, inject, signal } from '@angular/core';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, RouterLink } from '@angular/router';
import { DatePipe } from '@angular/common';
import { firstValueFrom, timeout } from 'rxjs';

interface SavedMessage { title: string; body: string; revision: string; updatedAt: string; }
@Component({
  selector: 'app-private-message',
  imports: [FormsModule, RouterLink, DatePipe],
  templateUrl: './private-message.html',
  styleUrl: './private-message.css',
})
export class PrivateMessage {
  readonly storyMode = inject(ActivatedRoute).snapshot.data['story'] === true;
  private readonly endpoint = this.storyMode ? '/api/private/story' : '/api/private/message';
  private readonly http = inject(HttpClient);
  private token = '';
  private revision: string | null = null;
  private readonly original = signal({ title: '', body: '' });
  readonly username = signal<string | null>(null);
  readonly expired = signal(false);
  readonly checking = signal(true);
  readonly busy = signal(false);
  readonly loaded = signal(false);
  readonly register = signal(false);
  readonly error = signal('');
  readonly status = signal('');
  readonly title = signal('');
  readonly body = signal('');
  readonly savedAt = signal<string | null>(null);
  readonly preview = signal(false);
  readonly dirty = computed(() => this.title() !== this.original().title || this.body() !== this.original().body);
  loginName = '';
  password = '';
  confirmation = '';

  constructor() { void this.initialize(); }
  @HostListener('window:beforeunload', ['$event'])
  beforeUnload(event: BeforeUnloadEvent): void { if (this.dirty()) event.preventDefault(); }
  canLeave(): boolean { return !this.dirty() || window.confirm('Tens alterações por guardar. Queres sair sem as guardar?'); }

  private async session(): Promise<void> {
    const result = await firstValueFrom(this.http.get<{ username: string | null; requestToken: string }>('/api/private/session').pipe(timeout(10000)));
    this.username.set(result.username);
    this.token = result.requestToken;
  }
  async initialize(): Promise<void> {
    this.checking.set(true); this.error.set('');
    try { await this.session(); if (this.username()) await this.load(); }
    catch { this.error.set('Não foi possível contactar o servidor. Verifica a ligação e tenta novamente.'); }
    finally { this.checking.set(false); }
  }
  async authenticate(): Promise<void> {
    if (this.busy()) return;
    if (this.expired() && this.username()?.toLowerCase() !== this.loginName.trim().toLowerCase()) {
      this.error.set('Volta a entrar na mesma conta para manter as alterações por guardar.'); return;
    }
    if (this.register() && this.password !== this.confirmation) { this.error.set('As palavras-passe não coincidem.'); return; }
    this.busy.set(true); this.error.set(''); this.status.set('');
    const credentials = { username: this.loginName.trim(), password: this.password };
    const resumeDraft = this.expired() && this.loaded();
    const wasExpired = this.expired();
    const draftOwner = this.username();
    try {
      await this.session();
      if (this.register()) {
        await firstValueFrom(this.http.post('/api/private/register', credentials, this.options()).pipe(timeout(10000)));
        this.register.set(false);
        this.status.set('Conta criada. A entrar…');
      }
      await firstValueFrom(this.http.post('/api/private/login', credentials, this.options()).pipe(timeout(10000)));
      await this.session();
      if (!resumeDraft) await this.load();
      this.expired.set(false);
      this.status.set('Sessão iniciada. Este texto é privado e só pode ser consultado pela tua conta através da aplicação.');
    } catch (error) { if (wasExpired) this.username.set(draftOwner); this.status.set(''); this.showError(error); }
    finally { this.password = ''; this.confirmation = ''; this.busy.set(false); }
  }
  switchMode(): void {
    this.register.update(value => !value); this.password = ''; this.confirmation = '';
    this.error.set(''); this.status.set('');
  }
  private options() { return { headers: { 'X-CSRF-TOKEN': this.token } }; }
  private async load(): Promise<void> {
    this.loaded.set(false);
    const result = await firstValueFrom(this.http.get<{ message: SavedMessage | null }>(this.endpoint).pipe(timeout(10000)));
    const message = result.message;
    this.title.set(message?.title ?? ''); this.body.set(message?.body ?? '');
    this.original.set({ title: this.title(), body: this.body() });
    this.revision = message?.revision ?? null; this.savedAt.set(message?.updatedAt ?? null);
    this.loaded.set(true);
  }
  async reloadSaved(): Promise<void> {
    if (this.busy() || !this.canLeave()) return;
    this.busy.set(true); this.error.set('');
    try { await this.session(); await this.load(); this.status.set('Versão guardada carregada.'); }
    catch (error) { this.showError(error); }
    finally { this.busy.set(false); }
  }
  async save(): Promise<void> {
    if (this.busy() || !this.loaded()) return;
    this.busy.set(true); this.error.set(''); this.status.set('');
    const title = this.title().trim(), body = this.body().trim();
    try {
      const saved = await firstValueFrom(this.http.put<{revision: string; updatedAt: string}>(this.endpoint,
        { title, body, revision: this.revision }, this.options()).pipe(timeout(10000)));
      this.revision = saved.revision; this.savedAt.set(saved.updatedAt);
      this.title.set(title); this.body.set(body); this.original.set({ title, body });
      this.status.set(this.storyMode ? 'História guardada no servidor. Continua privada e podes revê-la quando quiseres.' : 'Mensagem guardada no servidor. Continua privada e não está agendada para envio.');
    } catch (error) { this.showError(error); }
    finally { this.busy.set(false); }
  }
  downloadCopy(): void {
    if (this.busy() || !this.loaded() || !this.savedAt() || this.dirty()) return;
    this.error.set('');
    const saved = this.original();
    const text = `Memorlace — ${this.storyMode ? 'A Minha História' : 'A Minha Última Mensagem'}\nCópia pessoal · não publicada\nGuardada em: ${this.savedAt()}\n\n${saved.title}\n\n${saved.body}\n`;
    let url: string | undefined;
    const link = document.createElement('a');
    try {
      url = URL.createObjectURL(new Blob(['\uFEFF', text], { type: 'text/plain;charset=utf-8' }));
      link.href = url;
      link.download = this.storyMode ? 'memorlace-minha-historia.txt' : 'memorlace-minha-mensagem.txt';
      document.body.append(link);
      link.click();
      this.status.set('Download da cópia solicitado. O ficheiro contém a mensagem em texto simples; guarda-o num local privado.');
    } catch {
      this.error.set('Não foi possível descarregar a cópia. A mensagem continua guardada no servidor.');
    } finally {
      link.remove();
      if (url) { const objectUrl = url; window.setTimeout(() => URL.revokeObjectURL(objectUrl), 10000); }
    }
  }
  async copyText(): Promise<void> {
    if (this.busy() || !this.loaded() || !this.savedAt() || this.dirty()) return;
    this.error.set('');
    const saved = this.original();
    try {
      await navigator.clipboard.writeText(`${saved.title}\n\n${saved.body}`);
      this.status.set('Texto copiado. Podes colá-lo num documento privado no teu computador.');
    } catch { this.error.set('O navegador não permitiu copiar. Podes selecionar e copiar o texto manualmente no editor.'); }
  }
  async logout(): Promise<void> {
    if (this.busy() || !this.canLeave()) return;
    this.busy.set(true); this.error.set('');
    try {
      await firstValueFrom(this.http.post('/api/private/logout', {}, this.options()).pipe(timeout(10000)));
      this.title.set(''); this.body.set(''); this.original.set({title: '', body: ''});
      this.loaded.set(false); this.savedAt.set(null); this.revision = null; this.preview.set(false);
      this.username.set(null); await this.session(); this.status.set('Sessão terminada.');
    } catch (error) { this.showError(error); }
    finally { this.busy.set(false); }
  }
  private showError(error: unknown): void {
    if (error instanceof HttpErrorResponse && error.status === 401) {
      if (this.username()) { this.expired.set(true); this.register.set(false); this.loginName = this.username()!; }
      this.error.set(this.username() ? 'A sessão expirou. Volta a entrar na mesma conta; as alterações permanecem nesta página.' : 'Não foi possível entrar. Verifica os dados ou aguarda 15 minutos se houve várias tentativas falhadas.');
    } else if (error instanceof HttpErrorResponse && error.status === 429) {
      this.error.set('Demasiadas tentativas. Aguarda um minuto e tenta novamente.');
    } else if (error instanceof HttpErrorResponse && typeof error.error?.message === 'string') {
      this.error.set(error.error.message);
    } else {
      this.error.set('Não foi possível concluir o pedido. O texto permanece nesta página. Verifica a ligação; se tentaste guardar, reabre a versão guardada para confirmar o resultado.');
    }
  }
}
