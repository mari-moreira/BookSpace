import 'dart:async';

import 'package:book_space/components/app_bottom_nav.dart';
import 'package:book_space/components/book_card.dart';
import 'package:book_space/components/category_filter.dart';
import 'package:book_space/components/home_header.dart';
import 'package:book_space/core/app_colors.dart';
import 'package:book_space/core/autenticador.dart';
import 'package:book_space/core/usuario.dart';
import 'package:book_space/screens/book_detail_screen.dart';
import 'package:book_space/screens/favorites_screen.dart';
import 'package:book_space/services/livros_service.dart';
import 'package:flutter/material.dart';

/// Tela 1: cabeçalho + filtros de categoria + grade de livros + rodapé.
/// Os livros vêm do backend, aos poucos (lazy loading com cursor).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Usuario? usuario;

  // Livros já carregados (cresce a cada página)
  final List<Map<String, dynamic>> books = [];

  // Categorias vindas da API
  List<String> categories = ['Todos'];

  // O "marcador de página": null = não há mais livros para carregar
  int? proximoCursor;

  bool isLoading = true; // carregando a primeira página
  bool isLoadingMore = false; // carregando as páginas seguintes
  String? errorMessage;

  String selectedCategory = 'Todos';

  bool isSearching = false;
  String searchText = '';

  final ScrollController scrollController = ScrollController();
  Timer? debounce; // espera o usuário parar de digitar
  int requestId = 0; // descarta respostas antigas (ex.: busca digitada rápido)

  bool get temMais => proximoCursor != null;

  @override
  void initState() {
    super.initState();
    carregarUsuario();
    scrollController.addListener(onScroll);
    carregarCategorias();
    recarregar();
  }

  @override
  void dispose() {
    debounce?.cancel();
    scrollController.dispose();
    super.dispose();
  }

  // ---------- CARREGAMENTO ----------

  Future<void> carregarCategorias() async {
    try {
      final lista = await LivrosService.categorias();
      if (!mounted) return;
      setState(() => categories = ['Todos', ...lista]);
    } catch (e) {
      debugPrint('Erro ao carregar categorias: $e');
    }
  }

  /// Zera a lista e busca a PRIMEIRA página (usado ao filtrar ou pesquisar).
  Future<void> recarregar() async {
    final id = ++requestId;

    setState(() {
      isLoading = true;
      isLoadingMore = false;
      errorMessage = null;
      books.clear();
      proximoCursor = null;
    });

    try {
      final pagina = await LivrosService.listar(
        categoria: selectedCategory,
        busca: searchText,
      );
      if (!mounted || id != requestId) return;

      setState(() {
        books.addAll(pagina.itens);
        proximoCursor = pagina.proximoCursor;
        isLoading = false;
      });
      preencherTela();
    } catch (e) {
      debugPrint('Erro ao carregar livros: $e');
      if (!mounted || id != requestId) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  /// Busca a PRÓXIMA página usando o cursor e acrescenta no fim da lista.
  Future<void> carregarMais() async {
    if (isLoading || isLoadingMore || !temMais) return;

    final id = requestId;
    setState(() => isLoadingMore = true);

    try {
      final pagina = await LivrosService.listar(
        cursor: proximoCursor,
        categoria: selectedCategory,
        busca: searchText,
      );
      if (!mounted || id != requestId) return;

      setState(() {
        books.addAll(pagina.itens);
        proximoCursor = pagina.proximoCursor;
        isLoadingMore = false;
      });
      preencherTela();
    } catch (e) {
      debugPrint('Erro ao carregar mais livros: $e');
      if (!mounted || id != requestId) return;
      setState(() => isLoadingMore = false);
      aviso('Não foi possível carregar mais livros.');
    }
  }

  /// Chamado a cada rolagem: perto do fim da lista, pede a próxima página.
  void onScroll() {
    final pos = scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 300) {
      carregarMais();
    }
  }

  /// Se a primeira página não encher a tela, não existe rolagem para
  /// disparar o carregamento. Então pedimos mais até a tela encher.
  void preencherTela() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollController.hasClients) return;
      if (scrollController.position.maxScrollExtent <= 0) {
        carregarMais();
      }
    });
  }

  // ---------- USUÁRIO ----------

  Future<void> carregarUsuario() async {
    final u = await Autenticador.recuperarUsuario();
    if (!mounted) return;
    setState(() => usuario = u);
  }

  Future<void> onLoginTap() async {
    if (usuario == null) {
      final u = await Autenticador.login();
      if (!mounted) return;
      setState(() => usuario = u);
      aviso('Olá, ${u!.nome}!');
    } else {
      await Autenticador.logout();
      if (!mounted) return;
      setState(() => usuario = null);
      aviso('Você saiu da conta.');
    }
  }

  void aviso(String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  // ---------- TELA ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: HomeHeader(
        isSearching: isSearching,
        onSearchTap: () => setState(() => isSearching = true),
        onSearchClose: () {
          setState(() {
            isSearching = false;
            searchText = '';
          });
          recarregar();
        },
        // Espera 400 ms sem digitar antes de ir ao servidor
        onSearchChanged: (text) {
          searchText = text;
          debounce?.cancel();
          debounce = Timer(const Duration(milliseconds: 400), recarregar);
        },
        usuario: usuario,
        onLoginTap: onLoginTap,
      ),
      body: buildContent(),
      bottomNavigationBar: AppBottomNav(
        currentIndex: isSearching ? 1 : 0,
        onTap: (index) {
          if (index == 0) {
            setState(() {
              isSearching = false;
              searchText = '';
            });
            recarregar();
          } else if (index == 1) {
            setState(() => isSearching = true);
          } else if (index == 2) {
            if (usuario == null) {
              aviso('Faça login para ver seus favoritos.');
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FavoritesScreen()),
            );
          } else {
            aviso('Tela em breve!');
          }
        },
      ),
    );
  }

  Widget buildContent() {
    return Column(
      children: [
        const SizedBox(height: 12),

        // Os filtros ficam sempre visíveis
        CategoryFilter(
          categories: categories,
          selected: selectedCategory,
          onSelected: (category) {
            setState(() => selectedCategory = category);
            recarregar();
          },
        ),

        Expanded(child: buildLista()),
      ],
    );
  }

  /// Decide o que mostrar abaixo dos filtros: carregando, erro, vazio ou grade.
  Widget buildLista() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Não foi possível carregar os livros.\n'
                'Confira se o backend está no ar.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: recarregar,
                child: const Text('Tentar de novo'),
              ),
            ],
          ),
        ),
      );
    }

    if (books.isEmpty) {
      return const Center(
        child: Text(
          'Nenhum livro encontrado.',
          style: TextStyle(color: AppColors.secondary),
        ),
      );
    }

    // CustomScrollView = grade + rodapé (o indicador de "carregando mais")
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.65,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final book = books[index];
              return BookCard(
                book: book,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookDetailScreen(bookId: book['id']),
                    ),
                  );
                },
              );
            }, childCount: books.length),
          ),
        ),
        if (isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
          ),
      ],
    );
  }
}
