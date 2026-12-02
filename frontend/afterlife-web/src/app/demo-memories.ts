export const DEMO_PEOPLE = [
  { id: 'antonio', name: 'António Oliveira', initials: 'AO', role: 'Avô', biography: 'Guarda as recordações da infância na aldeia e das pequenas aventuras partilhadas com o irmão.' },
  { id: 'leonor', name: 'Leonor Oliveira', initials: 'LO', role: 'Avó', biography: 'Partilha as tradições da cozinha e os encontros de domingo que juntavam a família à mesma mesa.' },
  { id: 'clara', name: 'Clara Oliveira', initials: 'CO', role: 'Neta', biography: 'Recorda as férias com o avô, as conversas no jardim e a oliveira que plantaram juntos.' },
] as const;

export type DemoPersonId = typeof DEMO_PEOPLE[number]['id'];

export interface DemoMemory {
  id: number;
  narratorId: DemoPersonId;
  category: 'Histórias' | 'Tradições' | 'Lugares';
  year: string;
  title: string;
  person: string;
  narrator: string;
  text: string;
  paragraphs: readonly string[];
}

// All people, dates and accounts below are fictional demonstration content.
export const DEMO_MEMORIES: readonly DemoMemory[] = [
  {
    id: 1,
    narratorId: 'antonio',
    category: 'Histórias',
    year: '1968',
    title: 'A primeira bicicleta',
    person: 'António · avô',
    narrator: 'António Oliveira',
    text: 'António recordava as tardes em que aprendeu a andar de bicicleta, com o irmão a correr ao seu lado pelas ruas da aldeia.',
    paragraphs: [
      'A bicicleta era azul e tinha passado por vários primos antes de chegar às mãos de António. O selim estava um pouco alto, mas ele insistia que já conseguia alcançar os pedais.',
      'O irmão segurava a bicicleta pela parte de trás e prometia não a largar. Numa dessas tardes, António olhou para trás e percebeu que já seguia sozinho. Guardou a recordação daquela primeira volta como um pequeno momento de coragem.',
    ],
  },
  {
    id: 2,
    narratorId: 'leonor',
    category: 'Tradições',
    year: '1985',
    title: 'Domingos à volta da mesa',
    person: 'Leonor · avó',
    narrator: 'Leonor Oliveira',
    text: 'Na cozinha de Leonor, o pão chegava à mesa ainda quente. Cada domingo era uma oportunidade para reunir a família e ouvir uma nova história.',
    paragraphs: [
      'Leonor começava a preparar o almoço cedo. Enquanto a massa levedava, abria as janelas da cozinha e colocava a toalha de linho que reservava para os encontros da família.',
      'A receita nunca esteve escrita num caderno: media a farinha com a mesma chávena e reconhecia a massa pelo toque. Mais tarde, ensinou os netos a fazê-la, para que também eles pudessem repetir aquele ritual.',
    ],
  },
  {
    id: 3,
    narratorId: 'clara',
    category: 'Lugares',
    year: '2002',
    title: 'O jardim da nossa infância',
    person: 'Clara · neta',
    narrator: 'Clara Oliveira',
    text: 'Clara lembra-se de plantar uma pequena oliveira com o avô. Anos depois, a sombra daquela árvore continuava a ser o lugar preferido para conversar.',
    paragraphs: [
      'Clara levou um regador amarelo para o jardim e ajudou o avô a cobrir as raízes com terra. Combinaram que ela cuidaria da árvore sempre que viesse passar as férias.',
      'Com o tempo, a oliveira cresceu e ganhou um banco de madeira ao lado. Para Clara, aquele recanto passou a guardar as conversas, as leituras e as tardes tranquilas que partilhava com o avô.',
    ],
  },
];
