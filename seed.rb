# frozen_string_literal: true

require 'sqlite3'
require 'securerandom'

# Connect to the database
DB = SQLite3::Database.new('ralph.db')
DB.results_as_hash = true

# Create table if it doesn't exist
DB.execute <<-SQL
  CREATE TABLE IF NOT EXISTS listings (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    price TEXT,
    email TEXT NOT NULL,
    location TEXT,
    verified INTEGER DEFAULT 0,
    token TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
  );
SQL

# Clear existing data
DB.execute('DELETE FROM listings')

# Helper to generate token
def generate_token
  SecureRandom.hex(16)
end

# Seed data - 30 Brazilian listings (5 per category)
listings = [
  # community (5)
  {
    title: 'Grupo de corrida no Ibirapuera',
    description: 'Grupo de corrida para iniciantes e avancados. Encontros toda terca e quinta as 6h da manha no Parque Ibirapuera. Venha fazer parte!',
    category: 'community',
    price: nil,
    email: 'corrida.ibira@email.com',
    location: 'Sao Paulo, SP'
  },
  {
    title: 'Aulas de violao gratis',
    description: 'Ofereco aulas gratuitas de violao para iniciantes. Traga seu instrumento. Sabados a tarde na praca.',
    category: 'community',
    price: nil,
    email: 'violao.gratis@email.com',
    location: 'Rio de Janeiro, RJ'
  },
  {
    title: 'Voluntarios para ONG animal',
    description: 'Procuramos voluntarios para ajudar em abrigo de animais abandonados. Precisamos de pessoas para passeios, banhos e cuidados gerais.',
    category: 'community',
    price: nil,
    email: 'ong.animal.cwb@email.com',
    location: 'Curitiba, PR'
  },
  {
    title: 'Encontro de fotografos',
    description: 'Encontro mensal de fotografos amadores e profissionais. Troca de experiencias, saidas fotograficas e workshops.',
    category: 'community',
    price: nil,
    email: 'foto.bh@email.com',
    location: 'Belo Horizonte, MG'
  },
  {
    title: 'Clube do livro - reuniao semanal',
    description: 'Clube de leitura com encontros semanais. Lemos um livro por mes e discutimos aos domingos. Todos sao bem-vindos!',
    category: 'community',
    price: nil,
    email: 'clube.livro.poa@email.com',
    location: 'Porto Alegre, RS'
  },

  # housing (5)
  {
    title: 'Apartamento 2 quartos - Copacabana',
    description: 'Lindo apartamento de 2 quartos em Copacabana, a 2 quadras da praia. Mobiliado, com ar condicionado em todos os comodos. Condominio com piscina e academia.',
    category: 'housing',
    price: 'R$ 2.500',
    email: 'apto.copa@email.com',
    location: 'Rio de Janeiro, RJ'
  },
  {
    title: 'Kitnet mobiliada centro',
    description: 'Kitnet de 30m2 totalmente mobiliada no centro de Sao Paulo. Proximo ao metro. Ideal para estudantes ou profissionais.',
    category: 'housing',
    price: 'R$ 1.200',
    email: 'kitnet.sp@email.com',
    location: 'Sao Paulo, SP'
  },
  {
    title: 'Casa 3 quartos com quintal',
    description: 'Casa espaçosa com 3 quartos, sala ampla, cozinha e quintal grande. Bairro tranquilo e familiar. Aceita pets.',
    category: 'housing',
    price: 'R$ 1.800',
    email: 'casa.cwb@email.com',
    location: 'Curitiba, PR'
  },
  {
    title: 'Quarto em republica estudantil',
    description: 'Vaga em quarto individual em republica perto da UFMG. Casa com 4 quartos, 2 banheiros, cozinha compartilhada. Internet e contas inclusas.',
    category: 'housing',
    price: 'R$ 600',
    email: 'republica.bh@email.com',
    location: 'Belo Horizonte, MG'
  },
  {
    title: 'Cobertura duplex vista mar',
    description: 'Cobertura duplex de luxo com vista para o mar. 4 suites, piscina privativa, churrasqueira. Condominio de alto padrao.',
    category: 'housing',
    price: 'R$ 4.500',
    email: 'cobertura.ssa@email.com',
    location: 'Salvador, BA'
  },

  # jobs (5)
  {
    title: 'Desenvolvedor Ruby Pleno',
    description: 'Vaga para desenvolvedor Ruby on Rails com experiencia minima de 3 anos. Trabalho remoto, beneficios completos. Conhecimento em PostgreSQL e Redis desejavel.',
    category: 'jobs',
    price: 'R$ 8.000',
    email: 'vagas.dev@empresa.com',
    location: 'Sao Paulo, SP'
  },
  {
    title: 'Designer UX/UI remoto',
    description: 'Procuramos designer UX/UI para trabalho 100% remoto. Experiencia com Figma obrigatoria. Portfolio necessario.',
    category: 'jobs',
    price: 'R$ 6.000',
    email: 'design.bsb@empresa.com',
    location: 'Brasilia, DF'
  },
  {
    title: 'Gerente de restaurante',
    description: 'Restaurante tradicional busca gerente com experiencia em gestao de equipes. Horario integral, refeicao no local.',
    category: 'jobs',
    price: 'R$ 3.500',
    email: 'restaurante.for@email.com',
    location: 'Fortaleza, CE'
  },
  {
    title: 'Professor de ingles',
    description: 'Escola de idiomas contrata professor de ingles. Experiencia com certificacao internacional desejavel. Horario flexivel.',
    category: 'jobs',
    price: 'R$ 2.500',
    email: 'escola.rec@email.com',
    location: 'Recife, PE'
  },
  {
    title: 'Motorista de aplicativo',
    description: 'Oportunidade para motoristas de aplicativo. Carro proprio necessario. Ganhos de acordo com demanda. Flexibilidade de horarios.',
    category: 'jobs',
    price: 'R$ 3.000',
    email: 'motorista.mao@email.com',
    location: 'Manaus, AM'
  },

  # for-sale (5)
  {
    title: 'iPhone 14 Pro seminovo',
    description: 'iPhone 14 Pro 256GB, cor grafite. Seminovo, em perfeito estado. Acompanha caixa original e carregador. Bateria com 92% de saude.',
    category: 'for-sale',
    price: 'R$ 4.500',
    email: 'iphone.venda@email.com',
    location: 'Sao Paulo, SP'
  },
  {
    title: 'Sofa 3 lugares cinza',
    description: 'Sofa de 3 lugares em tecido cinza. Pouco uso, sem manchas ou rasgos. Medidas: 2m x 90cm. Entrego na regiao.',
    category: 'for-sale',
    price: 'R$ 800',
    email: 'sofa.rj@email.com',
    location: 'Rio de Janeiro, RJ'
  },
  {
    title: 'Bicicleta speed carbono',
    description: 'Bicicleta speed quadro carbono tamanho 54. Grupo Shimano 105. Rodas de aluminio. Perfeita para treinos e competicoes.',
    category: 'for-sale',
    price: 'R$ 3.200',
    email: 'bike.cwb@email.com',
    location: 'Curitiba, PR'
  },
  {
    title: 'Geladeira frost free',
    description: 'Geladeira Brastemp frost free 400L. Funcionando perfeitamente. Motivo da venda: mudanca.',
    category: 'for-sale',
    price: 'R$ 1.500',
    email: 'geladeira.ssa@email.com',
    location: 'Salvador, BA'
  },
  {
    title: 'Violao Takamine usado',
    description: 'Violao Takamine eletrico-acustico. Som excelente, cordas novas. Acompanha case rigido e correia.',
    category: 'for-sale',
    price: 'R$ 2.000',
    email: 'violao.poa@email.com',
    location: 'Porto Alegre, RS'
  },

  # services (5)
  {
    title: 'Eletricista 24 horas',
    description: 'Servicos eletricos residenciais e comerciais. Instalacoes, reparos, curto-circuito. Atendimento 24 horas. Orcamento gratis.',
    category: 'services',
    price: nil,
    email: 'eletricista.sp@email.com',
    location: 'Sao Paulo, SP'
  },
  {
    title: 'Faxineira diarista',
    description: 'Servicos de limpeza residencial. Trabalho com dedicacao e capricho. Disponivel de segunda a sabado. Referencias disponiveis.',
    category: 'services',
    price: nil,
    email: 'faxina.rj@email.com',
    location: 'Rio de Janeiro, RJ'
  },
  {
    title: 'Personal trainer domicilio',
    description: 'Personal trainer certificado. Atendimento em domicilio ou ao ar livre. Treinos personalizados para emagrecimento, ganho de massa ou condicionamento.',
    category: 'services',
    price: nil,
    email: 'personal.bsb@email.com',
    location: 'Brasilia, DF'
  },
  {
    title: 'Aulas particulares matematica',
    description: 'Professor de matematica oferece aulas particulares para ensino fundamental, medio e vestibular. Metodologia personalizada.',
    category: 'services',
    price: nil,
    email: 'matematica.bh@email.com',
    location: 'Belo Horizonte, MG'
  },
  {
    title: 'Fotografo eventos',
    description: 'Fotografo profissional para casamentos, aniversarios, formaturas e eventos corporativos. Album digital incluso.',
    category: 'services',
    price: nil,
    email: 'foto.for@email.com',
    location: 'Fortaleza, CE'
  },

  # gigs (5)
  {
    title: 'Freelancer edicao de video',
    description: 'Editor de video freelancer. Trabalho com Adobe Premiere e After Effects. Videos para YouTube, redes sociais e institucional.',
    category: 'gigs',
    price: 'R$ 150/hora',
    email: 'video.sp@email.com',
    location: 'Sao Paulo, SP'
  },
  {
    title: 'Garcom para evento',
    description: 'Garcom experiente disponivel para eventos, festas e casamentos. Profissional, pontual e bem apresentado.',
    category: 'gigs',
    price: 'R$ 200/dia',
    email: 'garcom.rj@email.com',
    location: 'Rio de Janeiro, RJ'
  },
  {
    title: 'Montador de moveis',
    description: 'Montagem de moveis de qualquer marca. Trabalho rapido e cuidadoso. Atendo toda a regiao metropolitana.',
    category: 'gigs',
    price: 'R$ 100/movel',
    email: 'montador.cwb@email.com',
    location: 'Curitiba, PR'
  },
  {
    title: 'DJ para festa',
    description: 'DJ profissional para festas, casamentos e eventos. Equipamento proprio. Repertorio variado: pop, funk, sertanejo, eletronica.',
    category: 'gigs',
    price: 'R$ 500/evento',
    email: 'dj.ssa@email.com',
    location: 'Salvador, BA'
  },
  {
    title: 'Pintor residencial',
    description: 'Pintor profissional para residencias e comercios. Paredes, portas, janelas. Trabalho limpo e organizado.',
    category: 'gigs',
    price: 'R$ 80/m2',
    email: 'pintor.rec@email.com',
    location: 'Recife, PE'
  }
]

# Insert all listings as verified
listings.each do |listing|
  DB.execute(
    'INSERT INTO listings (title, description, category, price, email, location, verified, token) VALUES (?, ?, ?, ?, ?, ?, 1, ?)',
    [
      listing[:title],
      listing[:description],
      listing[:category],
      listing[:price],
      listing[:email],
      listing[:location],
      generate_token
    ]
  )
end

puts "Seeded #{listings.length} listings successfully!"
puts "Breakdown by category:"
DB.execute('SELECT category, COUNT(*) as count FROM listings GROUP BY category ORDER BY category').each do |row|
  puts "  - #{row['category']}: #{row['count']}"
end
