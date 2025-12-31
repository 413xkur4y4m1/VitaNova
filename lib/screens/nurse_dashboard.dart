//screens/nurse_dashboard.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vita_nova/services/user_service.dart';
import 'package:vita_nova/services/chat_service.dart';
import 'package:vita_nova/models/models.dart';
import 'package:vita_nova/screens/edit_profile_screen.dart';
import 'package:vita_nova/screens/chat_screen.dart';
import 'package:vita_nova/screens/nurse_requests_screen.dart'; // ✅ IMPORTADO

class NurseDashboard extends StatefulWidget {
  const NurseDashboard({super.key});

  @override
  State<NurseDashboard> createState() => _NurseDashboardState();
}

class _NurseDashboardState extends State<NurseDashboard> {
  int _selectedIndex = 0;
  final UserService _userService = UserService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _userService.getCurrentUserStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (!snapshot.hasData) {
          return const Scaffold(
              body: Center(
                  child: Text('No se pudieron cargar los datos del usuario.')));
        }
        final user = snapshot.data!;

        // La lista de páginas ahora usa la pantalla de solicitudes real
        final List<Widget> pages = [
          const NurseHomeScreen(),
          const NurseRequestsScreen(), // ✅ AHORA ES LA PANTALLA FUNCIONAL
          const NurseChatsScreen(),
          EditProfileScreen(user: user),
        ];

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              onTap: (index) => setState(() => _selectedIndex = index),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.white,
              selectedItemColor: const Color(0xFF2C5F8D),
              unselectedItemColor: const Color(0xFF6B7280),
              selectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard),
                  label: 'Inicio',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.assignment_outlined),
                  activeIcon: Icon(Icons.assignment),
                  label: 'Solicitudes',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.chat_bubble_outline),
                  activeIcon: Icon(Icons.chat_bubble),
                  label: 'Chats',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person),
                  label: 'Perfil',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ===========================================
// PANTALLA HOME - ENFERMERA
// ===========================================
class NurseHomeScreen extends StatefulWidget {
  const NurseHomeScreen({super.key});

  @override
  State<NurseHomeScreen> createState() => _NurseHomeScreenState();
}

class _NurseHomeScreenState extends State<NurseHomeScreen> {
  final UserService _userService = UserService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      body: SafeArea(
        child: StreamBuilder<UserModel?>(
          stream: _userService.getCurrentUserStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final nurse = snapshot.data;
            final isAvailable = nurse?.isAvailable ?? false;

            return CustomScrollView(
              slivers: [
                SliverAppBar(
                  floating: true,
                  backgroundColor: Colors.white,
                  elevation: 0,
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hola,',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      Text(
                        nurse?.fullName.split(' ').first ?? 'Enfermera',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Row(
                        children: [
                          Text(
                            isAvailable ? 'Disponible' : 'No disponible',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isAvailable
                                  ? const Color(0xFF06A77D)
                                  : const Color(0xFF6B7280),
                            ),
                          ),
                          Switch(
                            value: isAvailable,
                            onChanged: (value) async {
                              await _userService.updateNurseAvailability(value);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(value
                                        ? '¡Ahora estás disponible!'
                                        : 'Marcado como no disponible'),
                                    backgroundColor: const Color(0xFF06A77D),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                            activeTrackColor:
                                const Color(0xFF06A77D).withOpacity(0.5),
                            inactiveTrackColor: Colors.black.withOpacity(0.1),
                            thumbColor: MaterialStateProperty.all(Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildStatsGrid(nurse),
                      const SizedBox(height: 24),
                      _buildProfileStatusCard(nurse),
                      const SizedBox(height: 24),
                      _buildSectionHeader('Próximas Citas', () {}),
                      const SizedBox(height: 12),
                      _buildUpcomingAppointments(),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatsGrid(UserModel? nurse) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Calificación',
          '${nurse?.rating?.toStringAsFixed(1) ?? "N/A"} ⭐',
          Icons.star,
          const Color(0xFFF59E0B),
        ),
        _buildStatCard(
          'Reseñas',
          '${nurse?.reviewCount ?? 0}',
          Icons.rate_review,
          const Color(0xFF2C5F8D),
        ),
        _buildStatCard(
          'Precio/Hora',
          '\$${nurse?.pricePerHour?.toStringAsFixed(0) ?? '0'}',
          Icons.attach_money,
          const Color(0xFF06A77D),
        ),
        _buildStatCard(
          'Este Mes',
          '\$0', // TODO: Calcular de reservas
          Icons.trending_up,
          const Color(0xFF4A9EC5),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileStatusCard(UserModel? nurse) {
    final hasPhoto = nurse?.profileImageUrl != null;
    final hasCertifications =
        nurse?.certifications != null && nurse!.certifications!.isNotEmpty;
    final hasDescription =
        nurse?.description != null && nurse!.description!.isNotEmpty;

    final completionScore = (hasPhoto ? 33 : 0) +
        (hasCertifications ? 33 : 0) +
        (hasDescription ? 34 : 0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF2C5F8D).withOpacity(0.1),
            const Color(0xFF00B4A8).withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Completa tu Perfil',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A))),
              Text('$completionScore%',
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C5F8D))),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: completionScore / 100,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF2C5F8D)),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 16),
          _buildProfileCheckItem('Foto de perfil', hasPhoto),
          _buildProfileCheckItem('Certificaciones', hasCertifications),
          _buildProfileCheckItem('Descripción profesional', hasDescription),
        ],
      ),
    );
  }

  Widget _buildProfileCheckItem(String label, bool isComplete) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            isComplete ? Icons.check_circle : Icons.circle_outlined,
            size: 20,
            color:
                isComplete ? const Color(0xFF06A77D) : const Color(0xFF9CA3AF),
          ),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  fontSize: 14,
                  color: isComplete
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFF6B7280))),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, VoidCallback? onSeeAll) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A))),
        if (onSeeAll != null)
          TextButton(
            onPressed: onSeeAll,
            child: const Text('Ver todas',
                style: TextStyle(
                    color: Color(0xFF2C5F8D), fontWeight: FontWeight.w600)),
          ),
      ],
    );
  }

  Widget _buildUpcomingAppointments() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: const Column(
        children: [
          Icon(Icons.calendar_today_outlined,
              size: 48, color: Color(0xFF9CA3AF)),
          SizedBox(height: 12),
          Text('No tienes citas programadas',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A))),
          SizedBox(height: 4),
          Text('Las solicitudes de tus pacientes aparecerán aquí',
              style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ===========================================
// PANTALLA CHATS - ENFERMERA (AHORA FUNCIONAL)
// ===========================================
class NurseChatsScreen extends StatelessWidget {
  const NurseChatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ChatService chatService = ChatService();
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFB),
      appBar: AppBar(
        title: const Text('Mis Chats'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
      ),
      body: StreamBuilder<List<ChatRoom>>(
        stream: chatService.getUserChats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text('Error al cargar chats: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No tienes conversaciones',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Tus chats con pacientes aparecerán aquí.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          final chats = snapshot.data!;

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: chats.length,
            separatorBuilder: (context, index) =>
                const Divider(height: 1, indent: 80),
            itemBuilder: (context, index) {
              final chat = chats[index];
              // Identificar el ID del otro usuario
              final otherUserId = currentUserId == chat.patientId
                  ? chat.nurseId
                  : chat.patientId;

              // Widget que construye el item de la lista
              return _ChatListItem(
                chat: chat,
                otherUserId: otherUserId,
              );
            },
          );
        },
      ),
    );
  }
}

// Widget auxiliar para cargar el perfil del otro usuario y mostrar el chat item
class _ChatListItem extends StatelessWidget {
  final ChatRoom chat;
  final String otherUserId;

  const _ChatListItem({required this.chat, required this.otherUserId});

  @override
  Widget build(BuildContext context) {
    final UserService userService = UserService();

    // FutureBuilder para obtener el UserModel del otro usuario
    return FutureBuilder<UserModel?>(
      future: userService.getUserById(otherUserId),
      builder: (context, userSnapshot) {
        if (!userSnapshot.hasData) {
          // Muestra un placeholder mientras carga
          return ListTile(
            leading:
                const CircleAvatar(radius: 28, backgroundColor: Colors.grey),
            title:
                Container(height: 16, width: 100, color: Colors.grey.shade200),
            subtitle:
                Container(height: 12, width: 150, color: Colors.grey.shade200),
          );
        }

        final otherUser = userSnapshot.data!;

        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            radius: 28,
            backgroundImage: otherUser.profileImageUrl != null
                ? NetworkImage(otherUser.profileImageUrl!)
                : null,
            child: otherUser.profileImageUrl == null
                ? Text(otherUser.fullName[0].toUpperCase(),
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.w600))
                : null,
          ),
          title: Text(otherUser.fullName,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(
            chat.lastMessage ?? 'Sin mensajes',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: chat.lastMessageTime != null
              ? Text(_formatTime(chat.lastMessageTime!))
              : null,
          onTap: () {
            // Navegación CORRECTA a ChatScreen
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatScreen(
                  chatId: chat.id, // El ID del chat
                  otherUser: otherUser, // El objeto UserModel completo
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    if (now.difference(dateTime).inDays == 0) {
      return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else {
      return '${dateTime.day}/${dateTime.month}';
    }
  }
}
