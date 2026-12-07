import { Routes } from '@angular/router';
import { leavePrivateMessage } from './private-message-guard';

export const routes: Routes = [
  { path: 'minha-historia', title: 'A Minha História — Memorlace', data: { story: true }, canDeactivate: [leavePrivateMessage], loadComponent: () => import('./private-message').then(m => m.PrivateMessage) },
  { path: 'minha-mensagem', title: 'A tua mensagem privada — Memorlace', canDeactivate: [leavePrivateMessage], loadComponent: () => import('./private-message').then(m => m.PrivateMessage) },
  { path: 'ultima-mensagem', title: 'A Minha Última Mensagem — Memorlace', loadComponent: () => import('./last-message').then(m => m.LastMessage) },
  { path: '', pathMatch: 'full', title: 'Memorlace — Histórias para as próximas gerações', loadComponent: () => import('./home').then(m => m.Home) },
  { path: 'memorias/:id', loadComponent: () => import('./memory-page').then(m => m.MemoryPage) },
  { path: '**', title: 'Página não encontrada — Memorlace', loadComponent: () => import('./not-found').then(m => m.NotFound) },
];
