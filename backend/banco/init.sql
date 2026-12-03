SET NAMES utf8mb4;

-- ===================== TABELAS =====================

CREATE TABLE usuarios (
  id     INT PRIMARY KEY,
  nome   VARCHAR(100) NOT NULL,
  email  VARCHAR(150),
  avatar VARCHAR(100)
);

CREATE TABLE livros (
  id               INT PRIMARY KEY,
  titulo           VARCHAR(200) NOT NULL,
  autor            VARCHAR(150) NOT NULL,
  genero           VARCHAR(80)  NOT NULL,
  ano_publicacao   INT,
  capa             VARCHAR(100) NOT NULL,
  avaliacao_media  DECIMAL(2,1),
  total_avaliacoes INT,
  sinopse          TEXT,
  paginas          INT,
  tempo_leitura    VARCHAR(30),
  editora          VARCHAR(100),
  idioma           VARCHAR(30),
  isbn_13          VARCHAR(20),
  formato          VARCHAR(30),
  INDEX idx_genero (genero)
);

CREATE TABLE tags (
  livro_id INT NOT NULL,
  nome     VARCHAR(80) NOT NULL,
  PRIMARY KEY (livro_id, nome),
  FOREIGN KEY (livro_id) REFERENCES livros(id)
);

CREATE TABLE comentarios (
  id              INT PRIMARY KEY AUTO_INCREMENT,
  livro_id        INT NOT NULL,
  usuario_id      INT NOT NULL,
  nota            TINYINT NOT NULL DEFAULT 0,
  texto           TEXT NOT NULL,
  data_publicacao DATETIME NOT NULL,
  curtidas        INT NOT NULL DEFAULT 0,
  INDEX idx_livro_cursor (livro_id, id),
  FOREIGN KEY (livro_id)   REFERENCES livros(id),
  FOREIGN KEY (usuario_id) REFERENCES usuarios(id)
);

CREATE TABLE favoritos (
  usuario_id INT NOT NULL,
  livro_id   INT NOT NULL,
  PRIMARY KEY (usuario_id, livro_id),
  FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
  FOREIGN KEY (livro_id)   REFERENCES livros(id)
);

CREATE TABLE curtidas_comentarios (
  usuario_id    INT NOT NULL,
  comentario_id INT NOT NULL,
  PRIMARY KEY (usuario_id, comentario_id),
  FOREIGN KEY (usuario_id)    REFERENCES usuarios(id),
  FOREIGN KEY (comentario_id) REFERENCES comentarios(id)
);

-- ===================== DADOS =====================

INSERT INTO usuarios (id, nome, email, avatar) VALUES
(1,   'Mariana',        'mariana@email.com', 'avatares/1.png'),
(10,  'Mariana Costa',  NULL, 'avatares/10.png'),
(22,  'João Pedro',     NULL, 'avatares/22.png'),
(35,  'Luiza Silva',    NULL, 'avatares/35.png'),
(42,  'Rafael Alves',   NULL, 'avatares/42.png'),
(51,  'Lucas Ferreira', NULL, 'avatares/51.png'),
(8,   'Camila Borges',  NULL, 'avatares/8.png'),
(77,  'Felipe Gomes',   NULL, 'avatares/77.png'),
(19,  'Bruno Martins',  NULL, 'avatares/19.png'),
(91,  'Sofia Almeida',  NULL, 'avatares/91.png'),
(66,  'Pedro Carvalho', NULL, 'avatares/66.png'),
(84,  'Carlos Mendes',  NULL, 'avatares/84.png'),
(102, 'Ana Beatriz',    NULL, 'avatares/102.png');

INSERT INTO livros (id, titulo, autor, genero, ano_publicacao, capa, avaliacao_media, total_avaliacoes, sinopse, paginas, tempo_leitura, editora, idioma, isbn_13, formato) VALUES
(1, 'O Segredo', 'Rhonda Byrne', 'Autoajuda', 2006, 'capas/1.jpg', 4.5, 1542,
 'Fragmentos de um Grande Segredo foram encontrados nas tradições orais, na literatura, nas religiões e nas filosofias ao longo dos séculos. Pela primeira vez, todas as peças do Segredo se juntam numa revelação que transformará a vida de todos os que o vivenciarem.',
 216, '3 horas', 'Sextante', 'Português', '978-8575422403', 'Capa comum'),
(2, 'Dona Flor e Seus Dois Maridos', 'Jorge Amado', 'Romance Brasileiro', 1966, 'capas/2.jpg', 4.8, 890,
 'Um dos romances mais conhecidos de Jorge Amado. Conta a história de Dona Flor, diretora da Escola de Culinária Sabor e Arte, que se vê dividida entre o amor de seus dois maridos: o malandro Vadinho, que volta como fantasma, e o recatado farmacêutico Teodoro.',
 544, '9 horas', 'Companhia das Letras', 'Português', '978-8535911704', 'Capa comum'),
(3, 'Gabriela, Cravo e Canela', 'Jorge Amado', 'Romance Brasileiro', 1958, 'capas/3.jpg', 4.7, 765,
 'A chegada da bela retirante Gabriela à cidade de Ilhéus, na Bahia, na década de 1920, transforma a vida do árabe Nacib e expõe as contradições de uma sociedade em transição entre o coronelismo e a modernidade.',
 336, '6 horas', 'Companhia das Letras', 'Português', '978-8535920980', 'Capa comum'),
(4, 'O Poder do Hábito', 'Charles Duhigg', 'Desenvolvimento Pessoal', 2012, 'capas/4.jpg', 4.8, 5430,
 'Charles Duhigg, repórter investigativo do New York Times, mostra que a chave para o sucesso é entender como os hábitos funcionam. O livro explora a ciência por trás da criação e transformação de hábitos na vida pessoal e nos negócios.',
 408, '7 horas', 'Objetiva', 'Português', '978-8539004119', 'Capa comum'),
(5, 'Seja Foda!', 'Caio Carneiro', 'Desenvolvimento Pessoal', 2017, 'capas/5.jpg', 4.6, 2100,
 'Aprenda comportamentos e atitudes necessários para conquistar resultados incríveis em todos os âmbitos da sua vida. O livro foca em como ter uma mentalidade vencedora e inspirar outras pessoas.',
 208, '3 horas', 'Buzz Editora', 'Português', '978-8593156267', 'Capa comum'),
(6, 'Como Fazer Amigos e Influenciar Pessoas', 'Dale Carnegie', 'Desenvolvimento Pessoal', 1936, 'capas/6.jpg', 4.9, 8500,
 'Um dos maiores clássicos de todos os tempos. Os princípios de Dale Carnegie ajudam o leitor a melhorar os seus relacionamentos pessoais e profissionais, através de técnicas simples e eficazes de comunicação e empatia.',
 256, '4 horas', 'Companhia Editora Nacional', 'Português', '978-8504020361', 'Capa comum'),
(7, 'Pai Rico, Pai Pobre', 'Robert T. Kiyosaki', 'Finanças Pessoais', 1997, 'capas/7.jpg', 4.8, 6200,
 'O livro desconstrói o mito de que é preciso ter um rendimento elevado para ser rico e explica a diferença entre trabalhar pelo dinheiro e fazer o dinheiro trabalhar para si.',
 336, '5 horas', 'Alta Books', 'Português', '978-8550801483', 'Capa comum'),
(8, 'A Sutil Arte de Ligar o F*da-se', 'Mark Manson', 'Autoajuda', 2016, 'capas/8.jpg', 4.6, 4800,
 'Uma abordagem franca e contraintuitiva para viver uma boa vida. O autor argumenta que os seres humanos são falhos e limitados e propõe que encontremos a coragem de aceitar as nossas imperfeições.',
 224, '3.5 horas', 'Intrínseca', 'Português', '978-8551002490', 'Capa comum'),
(9, 'O Alquimista', 'Paulo Coelho', 'Ficção', 1988, 'capas/9.jpg', 4.7, 9100,
 'A mágica história de Santiago, um jovem pastor andaluz que viaja da sua terra natal para o deserto egípcio em busca de um tesouro oculto perto das Pirâmides, aprendendo a ouvir o seu coração ao longo do caminho.',
 208, '3 horas', 'Paralela', 'Português', '978-8584390588', 'Capa comum'),
(10, 'O Milagre da Manhã', 'Hal Elrod', 'Desenvolvimento Pessoal', 2012, 'capas/10.jpg', 4.7, 3200,
 'Conheça o método simples e eficaz que vai proporcionar a vida dos sonhos, antes das 8 horas da manhã. O autor apresenta os benefícios de acordar cedo e desenvolver todo o seu potencial e as suas habilidades.',
 196, '3 horas', 'BestSeller', 'Português', '978-8576849940', 'Capa comum'),
(11, 'Fundamentos da Arquitetura de Software', 'Mark Richards e Neal Ford', 'Tecnologia', 2020, 'capas/11.jpg', 4.8, 342,
 'Não há regras simples para a criação de arquiteturas de software. Em vez disso, a arquitetura de software é um processo contínuo de tomada de decisões críticas. Este guia prático oferece uma visão abrangente dos padrões, princípios e práticas modernos.',
 432, '8 horas', 'Novatec Editora', 'Português', '978-8575228067', 'Capa comum'),
(12, 'Domain-Driven Design: Atacando as Complexidades no Coração do Software', 'Eric Evans', 'Tecnologia', 2003, 'capas/12.jpg', 4.7, 510,
 'Um livro clássico e fundamental para a comunidade de desenvolvimento. Eric Evans ensina como usar modelos de domínio para tornar o desenvolvimento de software corporativo complexo mais gerenciável e alinhado ao negócio.',
 528, '12 horas', 'Alta Books', 'Português', '978-8550800653', 'Capa comum');

INSERT INTO tags (livro_id, nome) VALUES
(1, 'Autoajuda'), (1, 'Motivação'), (1, 'Lei da Atração'),
(2, 'Ficção Brasileira'), (2, 'Clássico'), (2, 'Romance'),
(3, 'Ficção Brasileira'), (3, 'Regionalismo'), (3, 'Clássico'),
(4, 'Produtividade'), (4, 'Psicologia'), (4, 'Hábitos'),
(5, 'Motivação'), (5, 'Empreendedorismo'), (5, 'Carreira'),
(6, 'Comunicação'), (6, 'Liderança'), (6, 'Psicologia'),
(7, 'Educação Financeira'), (7, 'Investimentos'), (7, 'Economia'),
(8, 'Comportamento'), (8, 'Humor'), (8, 'Filosofia'),
(9, 'Fantasia'), (9, 'Espiritualidade'), (9, 'Aventura'),
(10, 'Rotina'), (10, 'Produtividade'), (10, 'Hábito'),
(11, 'Programação'), (11, 'Engenharia de Software'), (11, 'Sistemas'),
(12, 'Engenharia de Software'), (12, 'Design de Software'), (12, 'Programação Avançada');

INSERT INTO comentarios (id, livro_id, usuario_id, nota, texto, data_publicacao, curtidas) VALUES
(1001, 1, 10, 5, 'Mudou completamente a minha forma de pensar. Recomendo ler de mente aberta!', '2026-08-12 09:00:00', 45),
(1002, 2, 22, 5, 'Um retrato maravilhoso da Bahia. A escrita do Jorge Amado é simplesmente envolvente.', '2026-09-01 14:20:00', 112),
(1003, 3, 35, 4, 'Personagens icónicos! Um livro que te transporta para outra época.', '2026-10-05 18:45:00', 30),
(1004, 4, 42, 5, 'O conceito do "loop do hábito" (deixa, rotina, recompensa) aplicou-se perfeitamente na minha rotina de estudos de programação.', '2026-07-22 11:10:00', 89),
(1005, 5, 51, 4, 'Muito motivacional, ideal para ler quando se precisa de um empurrão para começar um projeto novo.', '2026-05-18 16:05:00', 15),
(1006, 6, 8,  5, 'Este livro deveria ser obrigatório em todas as escolas. Mudou a forma como interajo na faculdade e no trabalho.', '2026-09-20 20:30:00', 204),
(1007, 7, 77, 5, 'Conceitos fundamentais de ativos vs passivos explicados de forma brilhante.', '2026-03-11 13:40:00', 56),
(1008, 8, 19, 4, 'Uma leitura leve, mas com reflexões pesadas sobre prioridades e expectativas.', '2026-06-08 08:15:00', 41),
(1009, 9, 91, 5, 'Lindo! Uma metáfora maravilhosa sobre seguir os nossos sonhos.', '2026-08-30 17:22:00', 133),
(1010, 10, 66, 4, 'Difícil de implementar nos primeiros dias, mas a rotina de leitura e meditação matinal ajudam muito no foco diário.', '2026-02-15 06:30:00', 28),
(1011, 11, 84, 5, 'Excelente material de referência. A parte sobre trade-offs arquiteturais ajuda muito a estruturar o código em projetos reais.', '2026-09-15 10:30:00', 24),
(1012, 12, 102, 5, 'Apesar de ser de 2003, os conceitos aplicam-se a qualquer arquitetura moderna. Uma leitura densa, mas que vale cada página.', '2026-10-02 14:15:00', 42);