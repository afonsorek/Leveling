//
//  ContentViewModel.swift
//  Leveling
//
//  Created by Afonso Rekbaim on 07/08/25.
//

// ContentViewModel.swift

import SwiftUI
import SwiftData
import Combine

@MainActor
class ContentViewModel: ObservableObject {
    // MARK: - Properties
    var modelContext: ModelContext
    
    // We replace @Query with a standard array.
    private var allTasks: [TaskModel] = []
    
    // Published properties that the View will display.
    @Published var todoTasks: [TaskModel] = []
    @Published var completedTasks: [TaskModel] = []
    @Published var uniqueTaskDates: [Date] = []
    @Published var selectedDate: Date = .now {
        didSet {
            filterTasksForSelectedDate()
        }
    }
    
    @Published var user: UserModel
    
    // Timer Properties
    @Published var timeRemainingString: String = ""
    @Published var activeTimerTaskID: PersistentIdentifier?
    private var timer: AnyCancellable?
    
    // MARK: - Initializer
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        
        // Initialize the user.
        let userFetchDescriptor = FetchDescriptor<UserModel>()
        if let existingUser = try? modelContext.fetch(userFetchDescriptor).first {
            self.user = existingUser
        } else {
            let newUser = UserModel.null()
            modelContext.insert(newUser)
            self.user = newUser
        }
        
        loadInitialData()
    }
    
    // MARK: - Data Fetching
    
    // This is the new manual fetch method.
    func fetchAllTasks() {
        do {
            let descriptor = FetchDescriptor<TaskModel>(sortBy: [SortDescriptor(\.date, order: .reverse)])
            allTasks = try modelContext.fetch(descriptor)
        } catch {
            print("Error fetching tasks: \(error.localizedDescription)")
            allTasks = []
        }
    }
    
    func loadUser(){
        // Initialize the user.
        let userFetchDescriptor = FetchDescriptor<UserModel>()
        if let existingUser = try? modelContext.fetch(userFetchDescriptor).first {
            self.user = existingUser
        } else {
            let newUser = UserModel.null()
            modelContext.insert(newUser)
            self.user = newUser
        }
    }
    
    private func loadInitialData() {
        fetchAllTasks() // Fetch data first
        
        user.experience = 0
        for task in allTasks where task.completed {
            user.experience += 50
        }
        
        generateUniqueDates()
        self.selectedDate = uniqueTaskDates.first(where: { Calendar.current.isDateInToday($0) }) ?? uniqueTaskDates.first ?? .now
        filterTasksForSelectedDate()
    }
    
    // MARK: - Public Methods (Intents from the View)
    
    func addTask(date: Date = Date()) -> TaskModel {
        let newTask = TaskModel(date: date)
        modelContext.insert(newTask)
        // No need to save here, SwiftData does it automatically.
        // We just need to refresh our local data.
        filterTasksForSelectedDate()
        return newTask
    }
    
    func deleteTask(at offsets: IndexSet, from taskList: [TaskModel]) {
        for index in offsets {
            let taskToDelete = taskList[index]
            modelContext.delete(taskToDelete)
            if user.experience > 0{
                user.experience -= 50
            }
        }
        filterTasksForSelectedDate()
    }
    
    func toggleCompletion(for task: TaskModel) {
        let oldStatus = task.completed
        task.completed.toggle()
        updateExperience(wasCompleted: oldStatus, isNowCompleted: task.completed)
        if task.persistentModelID == activeTimerTaskID {
            stopTimer()
        }
        
        filterTasksForSelectedDate()
    }
    
    func startTimer(for task: TaskModel) {
        guard task.time > 0, !task.completed else { return }
        
        stopTimer()
        activeTimerTaskID = task.persistentModelID
        let endTime = Date().addingTimeInterval(Double(task.time))
        
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.updateTimer(for: task, endTime: endTime)
            }
    }
    
    func stopTimer() {
        timer?.cancel()
        timer = nil
        activeTimerTaskID = nil
        timeRemainingString = ""
    }
    
    // MARK: - Private Logic
    
    private func filterTasksForSelectedDate() {
        fetchAllTasks() // <<< IMPORTANT: Get the latest data before filtering
        
        let filtered = allTasks.filter { Calendar.current.isDate($0.date, equalTo: selectedDate, toGranularity: .day) }
        todoTasks = filtered.filter { !$0.completed }
        completedTasks = filtered.filter { $0.completed }
        
        generateUniqueDates()
    }
    
    private func generateUniqueDates() {
        let allDates = allTasks.map { Calendar.current.startOfDay(for: $0.date) }
        uniqueTaskDates = Array(Set(allDates)).sorted()
    }
    
    // ... all other methods like updateExperience, levelUpCheck, updateTimer remain the same ...
    private func updateExperience(wasCompleted: Bool, isNowCompleted: Bool) {
        guard wasCompleted != isNowCompleted else { return }
        
        withAnimation {
            // 1. Calculate the user's current total experience points.
            // We use Int for the calculation to avoid floating point inaccuracies.
            var totalExperience = (user.level - 1) * 1000 + Int(user.experience)
            
            // 2. Add or subtract 50 points.
            if isNowCompleted {
                totalExperience += 50
            } else {
                totalExperience -= 50
            }
            
            // Ensure experience never drops below zero.
            totalExperience = max(0, totalExperience)
            
            // 3. Recalculate the new level and experience from the new total.
            // Example: 5030 total XP -> 5030 / 1000 = 5. newLevel = 5 + 1 = 6
            // Example: 3970 total XP -> 3970 / 1000 = 3. newLevel = 3 + 1 = 4
            user.level = (totalExperience / 1000) + 1
            
            // Example: 5030 total XP -> 5030 % 1000 = 30. newExperience = 30.0
            // Example: 3970 total XP -> 3970 % 1000 = 970. newExperience = 970.0
            user.experience = Float(totalExperience % 1000)
        }
    }
    
    private func updateTimer(for task: TaskModel, endTime: Date) {
        guard task.persistentModelID == activeTimerTaskID else {
            stopTimer()
            return
        }
        
        let remainingSeconds = max(0, Int(round(endTime.timeIntervalSince(Date()))))
        
        if remainingSeconds > 0 {
            let hours = remainingSeconds / 3600
            let minutes = (remainingSeconds % 3600) / 60
            let seconds = remainingSeconds % 60
            timeRemainingString = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            timeRemainingString = "00:00:00"
            task.completed = true
            updateExperience(wasCompleted: false, isNowCompleted: true)
            stopTimer()
            filterTasksForSelectedDate()
        }
    }
}
