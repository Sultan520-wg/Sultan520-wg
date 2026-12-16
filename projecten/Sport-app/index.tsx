import React, { useState, useEffect, useCallback } from 'react';
import {
    View,
    Text,
    StyleSheet,
    ScrollView,
    TouchableOpacity,
    RefreshControl,
    ActivityIndicator,
    Platform,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Ionicons } from '@expo/vector-icons';

const API_URL = process.env.EXPO_PUBLIC_BACKEND_URL;

interface Team {
    id: string;
    name: string;
    short_name: string;
    sport: string;
    logo_emoji: string;
    country: string;
}

interface Match {
    id: string;
    sport: string;
    home_team: Team;
    away_team: Team;
    home_score: number;
    away_score: number;
    status: string;
    match_time: string;
    start_time: string;
    venue: string;
    league: string;
}

const SPORTS = ['all', 'football', 'basketball', 'cricket'];
const SPORT_ICONS: { [key: string]: string } = {
    all: 'apps',
    football: 'football',
    basketball: 'basketball',
    cricket: 'tennisball',
};

export default function LiveScoresScreen() {
    const [matches, setMatches] = useState<Match[]>([]);
    const [loading, setLoading] = useState(true);
    const [refreshing, setRefreshing] = useState(false);
    const [selectedSport, setSelectedSport] = useState('all');
    const [error, setError] = useState<string | null>(null);

    const fetchLiveMatches = useCallback(async () => {
        try {
            setError(null);
            const url = selectedSport === 'all'
                ? `${API_URL}/api/matches/live`
                : `${API_URL}/api/matches/live?sport=${selectedSport}`;

            const response = await fetch(url);
            if (!response.ok) throw new Error('Failed to fetch matches');
            const data = await response.json();
            setMatches(data);
        } catch (err) {
            setError('Unable to load matches. Pull to refresh.');
            console.error('Error fetching matches:', err);
        } finally {
            setLoading(false);
            setRefreshing(false);
        }
    }, [selectedSport]);

    useEffect(() => {
        fetchLiveMatches();
        // Auto refresh every 30 seconds for live scores
        const interval = setInterval(fetchLiveMatches, 30000);
        return () => clearInterval(interval);
    }, [fetchLiveMatches]);

    const onRefresh = useCallback(() => {
        setRefreshing(true);
        fetchLiveMatches();
    }, [fetchLiveMatches]);

    const getSportColor = (sport: string) => {
        switch (sport) {
            case 'football': return '#4CAF50';
            case 'basketball': return '#FF9800';
            case 'cricket': return '#2196F3';
            default: return '#FF6B35';
        }
    };

    const renderMatchCard = (match: Match) => (
        <TouchableOpacity key={match.id} style={styles.matchCard} activeOpacity={0.8}>
            <View style={styles.matchHeader}>
                <View style={[styles.sportBadge, { backgroundColor: getSportColor(match.sport) }]}>
                    <Text style={styles.sportText}>{match.sport.toUpperCase()}</Text>
                </View>
                <View style={styles.liveIndicator}>
                    <View style={styles.liveDot} />
                    <Text style={styles.liveText}>LIVE</Text>
                </View>
            </View>

            <Text style={styles.leagueText}>{match.league}</Text>

            <View style={styles.teamsContainer}>
                <View style={styles.teamRow}>
                    <Text style={styles.teamEmoji}>{match.home_team.logo_emoji}</Text>
                    <Text style={styles.teamName} numberOfLines={1}>{match.home_team.short_name}</Text>
                    <Text style={styles.score}>{match.home_score}</Text>
                </View>

                <View style={styles.teamRow}>
                    <Text style={styles.teamEmoji}>{match.away_team.logo_emoji}</Text>
                    <Text style={styles.teamName} numberOfLines={1}>{match.away_team.short_name}</Text>
                    <Text style={styles.score}>{match.away_score}</Text>
                </View>
            </View>

            <View style={styles.matchFooter}>
                <View style={styles.timeContainer}>
                    <Ionicons name="time-outline" size={14} color="#8E8E93" />
                    <Text style={styles.matchTime}>{match.match_time}</Text>
                </View>
                <Text style={styles.venueText} numberOfLines={1}>{match.venue}</Text>
            </View>
        </TouchableOpacity>
    );

    return (
        <SafeAreaView style={styles.container} edges={['top']}>
            <View style={styles.header}>
                <Text style={styles.headerTitle}>Live Scores</Text>
                <TouchableOpacity onPress={onRefresh} style={styles.refreshButton}>
                    <Ionicons name="refresh" size={24} color="#FF6B35" />
                </TouchableOpacity>
            </View>

            <ScrollView
                horizontal
                showsHorizontalScrollIndicator={false}
                style={styles.filterContainer}
                contentContainerStyle={styles.filterContent}
            >
                {SPORTS.map((sport) => (
                    <TouchableOpacity
                        key={sport}
                        style={[
                            styles.filterButton,
                            selectedSport === sport && styles.filterButtonActive,
                        ]}
                        onPress={() => setSelectedSport(sport)}
                    >
                        <Ionicons
                            name={SPORT_ICONS[sport] as any}
                            size={18}
                            color={selectedSport === sport ? '#FFFFFF' : '#8E8E93'}
                        />
                        <Text style={[
                            styles.filterText,
                            selectedSport === sport && styles.filterTextActive,
                        ]}>
                            {sport.charAt(0).toUpperCase() + sport.slice(1)}
                        </Text>
                    </TouchableOpacity>
                ))}
            </ScrollView>

            {loading ? (
                <View style={styles.centerContainer}>
                    <ActivityIndicator size="large" color="#FF6B35" />
                    <Text style={styles.loadingText}>Loading live matches...</Text>
                </View>
            ) : error ? (
                <View style={styles.centerContainer}>
                    <Ionicons name="cloud-offline" size={48} color="#8E8E93" />
                    <Text style={styles.errorText}>{error}</Text>
                </View>
            ) : matches.length === 0 ? (
                <View style={styles.centerContainer}>
                    <Ionicons name="football-outline" size={48} color="#8E8E93" />
                    <Text style={styles.emptyText}>No live matches right now</Text>
                    <Text style={styles.emptySubtext}>Check the schedule for upcoming games</Text>
                </View>
            ) : (
                <ScrollView
                    style={styles.matchList}
                    contentContainerStyle={styles.matchListContent}
                    refreshControl={
                        <RefreshControl
                            refreshing={refreshing}
                            onRefresh={onRefresh}
                            tintColor="#FF6B35"
                            colors={['#FF6B35']}
                        />
                    }
                    showsVerticalScrollIndicator={false}
                >
                    {matches.map(renderMatchCard)}
                </ScrollView>
            )}
        </SafeAreaView>
    );
}

const styles = StyleSheet.create({
    container: {
        flex: 1,
        backgroundColor: '#000000',
    },
    header: {
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        paddingHorizontal: 20,
        paddingVertical: 16,
    },
    headerTitle: {
        fontSize: 28,
        fontWeight: 'bold',
        color: '#FFFFFF',
    },
    refreshButton: {
        padding: 8,
    },
    filterContainer: {
        maxHeight: 50,
    },
    filterContent: {
        paddingHorizontal: 16,
        gap: 10,
    },
    filterButton: {
        flexDirection: 'row',
        alignItems: 'center',
        paddingHorizontal: 16,
        paddingVertical: 10,
        borderRadius: 20,
        backgroundColor: '#1C1C1E',
        marginRight: 10,
        gap: 6,
    },
    filterButtonActive: {
        backgroundColor: '#FF6B35',
    },
    filterText: {
        color: '#8E8E93',
        fontSize: 14,
        fontWeight: '600',
    },
    filterTextActive: {
        color: '#FFFFFF',
    },
    centerContainer: {
        flex: 1,
        justifyContent: 'center',
        alignItems: 'center',
        padding: 20,
    },
    loadingText: {
        marginTop: 12,
        fontSize: 16,
        color: '#8E8E93',
    },
    errorText: {
        marginTop: 12,
        fontSize: 16,
        color: '#8E8E93',
        textAlign: 'center',
    },
    emptyText: {
        marginTop: 12,
        fontSize: 18,
        color: '#FFFFFF',
        fontWeight: '600',
    },
    emptySubtext: {
        marginTop: 4,
        fontSize: 14,
        color: '#8E8E93',
    },
    matchList: {
        flex: 1,
    },
    matchListContent: {
        padding: 16,
        paddingBottom: 100,
    },
    matchCard: {
        backgroundColor: '#1C1C1E',
        borderRadius: 16,
        padding: 16,
        marginBottom: 12,
    },
    matchHeader: {
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        marginBottom: 8,
    },
    sportBadge: {
        paddingHorizontal: 10,
        paddingVertical: 4,
        borderRadius: 8,
    },
    sportText: {
        color: '#FFFFFF',
        fontSize: 10,
        fontWeight: 'bold',
    },
    liveIndicator: {
        flexDirection: 'row',
        alignItems: 'center',
        gap: 6,
    },
    liveDot: {
        width: 8,
        height: 8,
        borderRadius: 4,
        backgroundColor: '#FF3B30',
    },
    liveText: {
        color: '#FF3B30',
        fontSize: 12,
        fontWeight: 'bold',
    },
    leagueText: {
        color: '#8E8E93',
        fontSize: 12,
        marginBottom: 12,
    },
    teamsContainer: {
        gap: 12,
    },
    teamRow: {
        flexDirection: 'row',
        alignItems: 'center',
    },
    teamEmoji: {
        fontSize: 24,
        width: 36,
    },
    teamName: {
        flex: 1,
        color: '#FFFFFF',
        fontSize: 16,
        fontWeight: '600',
    },
    score: {
        color: '#FFFFFF',
        fontSize: 24,
        fontWeight: 'bold',
        minWidth: 40,
        textAlign: 'right',
    },
    matchFooter: {
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        marginTop: 12,
        paddingTop: 12,
        borderTopWidth: 1,
        borderTopColor: '#2C2C2E',
    },
    timeContainer: {
        flexDirection: 'row',
        alignItems: 'center',
        gap: 4,
    },
    matchTime: {
        color: '#FF6B35',
        fontSize: 14,
        fontWeight: '600',
    },
    venueText: {
        color: '#8E8E93',
        fontSize: 12,
        maxWidth: '60%',
    },
});
