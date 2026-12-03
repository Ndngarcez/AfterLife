import { Routes } from '@angular/router';

export const routes: Routes = [
  { path: 'ultima-mensagem', title: 'A Minha Última Mensagem — AfterLife', loadComponent: () => import('./last-message').then(m => m.LastMessage) },
  { path: '', pathMatch: 'full', title: 'AfterLife — Histórias para as próximas gerações', loadComponent: () => import('./home').then(m => m.Home) },
  { path: 'memorias/:id', loadComponent: () => import('./memory-page').then(m => m.MemoryPage) },
  { path: '**', title: 'Página não encontrada — AfterLife', loadComponent: () => import('./not-found').then(m => m.NotFound) },
];
