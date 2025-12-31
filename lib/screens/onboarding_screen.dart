//lib/screens/onboarding_screen.dart
import 'package:flutter/material.dart';
import 'package:vita_nova/screens/auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPageData> _onboardingPages = [
    OnboardingPageData(
      title: 'Encuentra Cuidado Profesional',
      description:
          'Conecta con enfermeras certificadas y verificadas cerca de ti. Atención profesional cuando más lo necesitas.',
      illustration: _NurseIllustration(),
      color: Color(0xFF2C5F8D),
      accentColor: Color(0xFF00B4A8),
    ),
    OnboardingPageData(
      title: 'Agenda en Minutos',
      description:
          'Revisa disponibilidad en tiempo real, compara precios y agenda tu cita de forma rápida y segura.',
      illustration: _CalendarIllustration(),
      color: Color(0xFF4A9EC5),
      accentColor: Color(0xFF2C5F8D),
    ),
    OnboardingPageData(
      title: 'Confianza Garantizada',
      description:
          'Perfiles verificados, reseñas reales y comunicación directa. Tu tranquilidad es nuestra prioridad.',
      illustration: _TrustIllustration(),
      color: Color(0xFF00B4A8),
      accentColor: Color(0xFF06A77D),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header con logo y skip
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Logo o nombre
                  Text(
                    'VITA-NOVA',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C5F8D),
                      letterSpacing: 1,
                    ),
                  ),
                  
                  // Skip button
                  if (_currentPage != _onboardingPages.length - 1)
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                              builder: (context) => AuthScreen()),
                        );
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Color(0xFF6B7280),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                      ),
                      child: const Text(
                        'Saltar',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // PageView con ilustraciones
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _onboardingPages.length,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemBuilder: (context, index) {
                  return OnboardingPage(
                    data: _onboardingPages[index],
                    pageIndex: index,
                    currentPage: _currentPage,
                  );
                },
              ),
            ),

            // Bottom section: Indicators + Button
            Container(
              padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Page Indicators
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_onboardingPages.length, (index) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        margin: const EdgeInsets.symmetric(horizontal: 5.0),
                        height: 8.0,
                        width: _currentPage == index ? 32.0 : 8.0,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? Color(0xFF2C5F8D)
                              : Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 28),

                  // Action Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage == _onboardingPages.length - 1) {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                                builder: (context) => AuthScreen()),
                          );
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOut,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF2C5F8D),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _currentPage == _onboardingPages.length - 1
                            ? 'Comenzar'
                            : 'Siguiente',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingPageData {
  final String title;
  final String description;
  final Widget illustration;
  final Color color;
  final Color accentColor;

  OnboardingPageData({
    required this.title,
    required this.description,
    required this.illustration,
    required this.color,
    required this.accentColor,
  });
}

class OnboardingPage extends StatelessWidget {
  final OnboardingPageData data;
  final int pageIndex;
  final int currentPage;

  const OnboardingPage({
    super.key,
    required this.data,
    required this.pageIndex,
    required this.currentPage,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = pageIndex == currentPage;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: isActive ? 1.0 : 0.3,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ilustración
            Flexible(
              flex: 3,
              child: Container(
                constraints: BoxConstraints(maxHeight: 320),
                child: data.illustration,
              ),
            ),

            const SizedBox(height: 48),

            // Contenido de texto
            Flexible(
              flex: 2,
              child: Column(
                children: [
                  // Title
                  Text(
                    data.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                      height: 1.2,
                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Description
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      data.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF6B7280),
                        height: 1.5,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================
// ILUSTRACIONES PERSONALIZADAS
// ============================================

// Ilustración 1: Enfermera con escudo verificado
class _NurseIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Círculo de fondo con gradiente
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2C5F8D).withOpacity(0.1),
                  Color(0xFF00B4A8).withOpacity(0.1),
                ],
              ),
              shape: BoxShape.circle,
            ),
          ),

          // Contenedor principal
          Container(
            width: 220,
            height: 220,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2C5F8D),
                  Color(0xFF00B4A8),
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF2C5F8D).withOpacity(0.3),
                  blurRadius: 30,
                  offset: Offset(0, 15),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Ícono de persona/enfermera
                Icon(
                  Icons.person,
                  size: 100,
                  color: Colors.white.withOpacity(0.9),
                ),
                
                // Badge verificado
                Positioned(
                  bottom: 35,
                  right: 45,
                  child: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Color(0xFF06A77D),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.check,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Cruz médica decorativa
          Positioned(
            top: 20,
            right: 30,
            child: Icon(
              Icons.medical_services,
              size: 32,
              color: Color(0xFF00B4A8).withOpacity(0.3),
            ),
          ),
          
          Positioned(
            bottom: 30,
            left: 25,
            child: Icon(
              Icons.favorite,
              size: 28,
              color: Color(0xFF2C5F8D).withOpacity(0.3),
            ),
          ),
        ],
      ),
    );
  }
}

// Ilustración 2: Calendario con horarios
class _CalendarIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Fondo decorativo
          Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF4A9EC5).withOpacity(0.1),
                  Color(0xFF2C5F8D).withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(32),
            ),
          ),

          // Calendario principal
          Container(
            width: 230,
            height: 230,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF4A9EC5).withOpacity(0.3),
                  blurRadius: 30,
                  offset: Offset(0, 15),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header del calendario
                Container(
                  height: 60,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF4A9EC5), Color(0xFF2C5F8D)],
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(
                      7,
                      (index) => Container(
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.6),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                ),

                // Grid de días
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: GridView.builder(
                      physics: NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 5,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: 15,
                      itemBuilder: (context, index) {
                        bool isSelected = index == 7;
                        return Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Color(0xFF00B4A8)
                                : Color(0xFFF8FAFB),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white
                                    : Color(0xFFD1D5DB),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Ícono de reloj flotante
          Positioned(
            bottom: -10,
            right: 20,
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF00B4A8), Color(0xFF06A77D)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFF00B4A8).withOpacity(0.4),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.access_time,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Ilustración 3: Estrellas y escudo de confianza
class _TrustIllustration extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Fondo con gradiente
          Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF00B4A8).withOpacity(0.15),
                  Color(0xFF06A77D).withOpacity(0.15),
                ],
              ),
              shape: BoxShape.circle,
            ),
          ),

          // Escudo principal
          Container(
            width: 180,
            height: 200,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF00B4A8),
                  Color(0xFF06A77D),
                ],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(90),
                topRight: Radius.circular(90),
                bottomLeft: Radius.circular(90),
                bottomRight: Radius.circular(90),
              ),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF00B4A8).withOpacity(0.4),
                  blurRadius: 30,
                  offset: Offset(0, 15),
                ),
              ],
            ),
            child: Icon(
              Icons.security,
              size: 90,
              color: Colors.white,
            ),
          ),

          // Estrellas flotantes
          Positioned(
            top: 40,
            left: 50,
            child: _StarWidget(size: 32, color: Color(0xFFF59E0B)),
          ),
          Positioned(
            top: 30,
            right: 60,
            child: _StarWidget(size: 24, color: Color(0xFFF59E0B)),
          ),
          Positioned(
            bottom: 50,
            left: 40,
            child: _StarWidget(size: 28, color: Color(0xFFF59E0B)),
          ),
          Positioned(
            bottom: 60,
            right: 50,
            child: _StarWidget(size: 20, color: Color(0xFFF59E0B)),
          ),

          // Badge de verificación
          Positioned(
            top: 100,
            right: 20,
            child: Container(
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.check_circle,
                color: Color(0xFF06A77D),
                size: 28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarWidget extends StatelessWidget {
  final double size;
  final Color color;

  const _StarWidget({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Icon(
        Icons.star,
        size: size,
        color: color,
      ),
    );
  }
}