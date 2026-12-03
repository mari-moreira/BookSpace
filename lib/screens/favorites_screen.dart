import 'dart:async';

import 'package:flutter/material.dart';

import 'package:book_space/components/app_bottom_nav.dart';
import 'package:book_space/components/book_card.dart';
import 'package:book_space/components/home_header.dart';
import 'package:book_space/core/app_colors.dart';
import 'package:book_space/core/autenticador.dart';
import 'package:book_space/core/usuario.dart';
import 'package:book_space/screens/book_detail_screen.dart';
import 'package:book_space/services/likes_service.dart';

/// Mostra os livros favoritados pelo usuário logado (vindos do backend).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  Usuario? usuario;

  final List<Map<String, dynamic>> books = [];
  int? proximoCursor; // null = não há mais favoritos para carregar

  bool isLoading = true;
  bool isLoadingMore = false;
  String? errorMessage;

  bool isSearching = false;
  String searchText = '';

  final ScrollController scrollController = ScrollController();
  Timer? debounce;
  int requestId = 0;

  bool get temMais => proximoCursor != null;

  @override
  void initState() {
    super.initState();
    scrollController.addListener(onScroll);
    iniciar();
  }

  @override
  void dispose() {
    debounce?.cancel();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> iniciar() async {
    final u = await Autenticador.recuperarUsuario();
    if (!mounted) return;
    setState(() => usuario = u);
    await recarregar();
  }

  // ---------- CARREGAMENTO ----------

  /// Zera a lista e busca a PRIMEIRA página de favoritos.
  Future<void> recarregar() async {
    final id = ++requestId;

    if (usuario == null) {
      setState(() {
        books.clear();
        proximoCursor = null;
        isLoading = false;
      });
      return;
    }

    setState(() {
      isLoading = true;
      isLoadingMore = false;
      errorMessage = null;
      books.clear();
      proximoCursor = null;
    });

    try {
      final pagina = await LikesService.favoritos(
        usuario!.id,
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
      debugPrint('Erro ao carregar favoritos: $e');
      if (!mounted || id != requestId) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  /// Busca a PRÓXIMA página usando o cursor.
  Future<void> carregarMais() async {
    if (isLoading || isLoadingMore || !temMais || usuario == null) return;

    final id = requestId;
    setState(() => isLoadingMore = true);

    try {
      final pagina = await LikesService.favoritos(
        usuario!.id,
        cursor: proximoCursor,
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
      debugPrint('Erro ao carregar mais favoritos: $e');
      if (!mounted || id != requestId) return;
      setState(() => isLoadingMore = false);
      aviso('Não foi possível carregar mais favoritos.');
    }
  }

  void onScroll() {
    final pos = scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 300) {
      carregarMais();
    }
  }

  /// Se a página não encher a tela, não há rolagem para disparar o
  /// carregamento: pedimos mais até encher.
  void preencherTela() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollController.hasClients) return;
      if (scrollController.position.maxScrollExtent <= 0) {
        carregarMais();
      }
    });
  }

  // ---------- USUÁRIO ----------

  void aviso(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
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
      aviso('Você saiu da sua conta.');
    }
    await recarregar();
  }

  void irParaInicio() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  // ---------- TELA ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.third,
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
        onSearchChanged: (value) {
          searchText = value;
          debounce?.cancel();
          debounce = Timer(const Duration(milliseconds: 400), recarregar);
        },
        usuario: usuario,
        onLoginTap: onLoginTap,
      ),
      body: buildContent(),
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onTap: (index) {
          if (index == 0 || index == 1) {
            irParaInicio();
          } else if (index == 3) {
            aviso('Tela de perfil em breve!');
          }
        },
      ),
    );
  }

  Widget buildContent() {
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
                'Não foi possível carregar os favoritos.\n'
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
      final mensagem = usuario == null
          ? 'Faça login para ver seus favoritos.'
          : searchText.trim().isNotEmpty
          ? 'Nenhum favorito encontrado para "$searchText".'
          : 'Você ainda não favoritou nenhum livro.\n'
                'Toque no coração dentro de um livro para salvá-lo aqui.';

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(mensagem, textAlign: TextAlign.center),
        ),
      );
    }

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
                  ).then((_) {
                    // Ao voltar, o livro pode ter sido desfavoritado
                    recarregar();
                  });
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
