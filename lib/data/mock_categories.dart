import 'package:flutter/material.dart';
import '../models/category_model.dart';

final List<CategoryModel> mockCategories = [
  const CategoryModel(id: 'culture_generale', name: 'Culture Générale', description: 'Testez vos connaissances générales', icon: Icons.public, color: Color(0xFF4169E1), questionCount: 30),
  const CategoryModel(id: 'histoire', name: 'Histoire', description: 'Revivez les grands moments de l\'histoire', icon: Icons.account_balance, color: Color(0xFFE67E22), questionCount: 30),
  const CategoryModel(id: 'geographie', name: 'Géographie', description: 'Explorez le monde et ses merveilles', icon: Icons.map, color: Color(0xFF2ECC71), questionCount: 30),
  const CategoryModel(id: 'sciences', name: 'Sciences', description: 'Physique, chimie, biologie et plus', icon: Icons.science, color: Color(0xFF2B4BC9), questionCount: 30),
  const CategoryModel(id: 'informatique', name: 'Informatique', description: 'Programmation, réseaux et technologie', icon: Icons.computer, color: Color(0xFF1ABC9C), questionCount: 30),
  const CategoryModel(id: 'football', name: 'Football', description: 'Le sport le plus populaire au monde', icon: Icons.sports_soccer, color: Color(0xFF27AE60), questionCount: 30),
  const CategoryModel(id: 'basketball', name: 'Basketball', description: 'NBA, joueurs et records', icon: Icons.sports_basketball, color: Color(0xFFE74C3C), questionCount: 30),
  const CategoryModel(id: 'cinema', name: 'Cinéma', description: 'Films, acteurs et Oscars', icon: Icons.movie, color: Color(0xFF8E44AD), questionCount: 30),
  const CategoryModel(id: 'series_tv', name: 'Séries TV', description: 'Séries populaires et classiques', icon: Icons.tv, color: Color(0xFF2C3E50), questionCount: 30),
  const CategoryModel(id: 'musique', name: 'Musique', description: 'Artistes, groupes et instrumentistes', icon: Icons.music_note, color: Color(0xFFE91E63), questionCount: 30),
  const CategoryModel(id: 'animaux', name: 'Animaux', description: 'Faune et créatures du monde', icon: Icons.pets, color: Color(0xFF795548), questionCount: 30),
  const CategoryModel(id: 'nature', name: 'Nature', description: 'Planète Terre et environnement', icon: Icons.eco, color: Color(0xFF4CAF50), questionCount: 30),
  const CategoryModel(id: 'espace', name: 'Espace', description: 'Univers, étoiles et planètes', icon: Icons.rocket, color: Color(0xFF1A237E), questionCount: 30),
  const CategoryModel(id: 'mathematiques', name: 'Mathématiques', description: 'Nombres, calculs et géométrie', icon: Icons.calculate, color: Color(0xFF00BCD4), questionCount: 30),
  const CategoryModel(id: 'langues', name: 'Langues', description: 'Linguistique et culture', icon: Icons.translate, color: Color(0xFFFF9800), questionCount: 30),
  const CategoryModel(id: 'jeux_video', name: 'Jeux Vidéo', description: 'Consoles, jeux et développeurs', icon: Icons.sports_esports, color: Color(0xFF673AB7), questionCount: 30),
  const CategoryModel(id: 'technologie', name: 'Technologie', description: 'Innovations et gadgets', icon: Icons.devices, color: Color(0xFF607D8B), questionCount: 30),
  const CategoryModel(id: 'business', name: 'Business', description: 'Entreprises, économie et marché', icon: Icons.business_center, color: Color(0xFF3F51B5), questionCount: 30),
  const CategoryModel(id: 'medecine', name: 'Médecine', description: 'Corps humain et santé', icon: Icons.local_hospital, color: Color(0xFFF44336), questionCount: 30),
  const CategoryModel(id: 'art', name: 'Art', description: 'Peinture, sculpture et musées', icon: Icons.palette, color: Color(0xFFCDDC39), questionCount: 30),
];
