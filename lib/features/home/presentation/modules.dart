import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

class Module {
  const Module(
    this.id,
    this.title,
    this.subtitle,
    this.icon,
    this.color, {
    this.tab = 0,
    this.section = 0,
  });
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int tab;
  final int section;
}

List<Module> modulesOf(AppLocalizations l) => [
  Module(
    'tasks',
    l.tasks,
    l.dTasks,
    Icons.task_alt,
    const Color(0xFF8B5CF6),
    tab: 1,
  ),
  Module(
    'connect',
    l.connect,
    l.dConnect,
    Icons.forum_outlined,
    const Color(0xFF2DD4BF),
  ),
  Module(
    'market',
    l.market,
    l.dMarket,
    Icons.storefront_outlined,
    const Color(0xFFF59E0B),
    tab: 3,
  ),
  Module(
    'discover',
    l.discover,
    l.dDiscover,
    Icons.newspaper,
    const Color(0xFF3B82F6),
    tab: 3,
    section: 1,
  ),
  Module(
    'movies',
    l.movies,
    l.dMovies,
    Icons.movie_outlined,
    const Color(0xFFEC4899),
    tab: 3,
    section: 2,
  ),
];
