// ContentView.swift

import SwiftUI
import SwiftData

struct ContentContainerView: View {
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        ContentView(viewModel: ContentViewModel(modelContext: modelContext))
    }
}


struct ContentView: View {
    @StateObject private var viewModel: ContentViewModel
    
    @State private var path = NavigationPath()
    
    @State private var showAlert = false
    @State private var showBadAlert = false
    
    // The view now receives its already-initialized ViewModel
    init(viewModel: ContentViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }
    
    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                // Use a computed property for the background color
                appBackgroundColor.ignoresSafeArea()
                
                VStack{
                    HStack{
                        Text("Today is \(Date.now.formatted(date: .abbreviated, time: .omitted))")
                            .italic()
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(.horizontal)
                    
                    Spacer()
                    if viewModel.todoTasks.isEmpty && viewModel.completedTasks.isEmpty {
                        noTasksView
                    } else {
                        taskList
                    }
                    Spacer()
                }
                
                VStack {
                    Spacer()
                    userProfileLink
                }
            }
            .navigationTitle("Daily Quests")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading){
                    calendarToolbar
                }
                
                ToolbarItemGroup(placement: .topBarTrailing){
                    addTaskToolbar
                }
            }
            .navigationDestination(for: TaskModel.self) { task in
                EditTaskView(task: task)
            }
            .onChange(of: viewModel.user.level) { oV, nV in
                if oV > nV{
                    showAlert.toggle()
                } else {
                    showBadAlert.toggle()
                }
            }
            .alert("Level UP!", isPresented: $showAlert) {
                Button("Thank's", role: .cancel) {showAlert.toggle()}
            } message: {
                Text("Congrats, you just leveled up. Keep up the good work!")
            }
            .alert("Level Down :/", isPresented: $showBadAlert) {
                Button("Ok", role: .cancel) {showBadAlert.toggle()}
            } message: {
                Text("That is ok, you can still catch up!")
            }

        }
    }
    
    // MARK: - View Components
    private var appBackgroundColor: Color {
#if os(visionOS)
        .clear
#else
        Color(uiColor: .systemGroupedBackground)
#endif
    }
    
    private var taskList: some View {
        List {
            if !viewModel.todoTasks.isEmpty {
                Section("TODO for \(viewModel.selectedDate.formatted(date: .abbreviated, time: .omitted))") {
                    ForEach(viewModel.todoTasks) { task in
                        TaskRowView(viewModel: viewModel, task: task)
                    }
                    .onDelete { offsets in
                        viewModel.deleteTask(at: offsets, from: viewModel.todoTasks)
                    }
                }
            }
            
            if !viewModel.completedTasks.isEmpty {
                Section("Completed") {
                    ForEach(viewModel.completedTasks) { task in
                        TaskRowView(viewModel: viewModel, task: task)
                    }
                    .onDelete { offsets in
                        viewModel.deleteTask(at: offsets, from: viewModel.completedTasks)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private var noTasksView: some View {
        VStack {
            Image(systemName: "shield.checkmark")
                .font(.largeTitle)
                .padding(.bottom, 4)
            Text("No Quests for Today")
                .font(.headline)
            Text("Click the '+' button to add a new one.")
                .foregroundStyle(.secondary)
        }
        .padding()
    }
    
    private var userProfileLink: some View {
        NavigationLink {
            EditUserView(user: viewModel.user, vm: viewModel)
        } label: {
            HStack {
                Image(uiImage: UIImage(data: viewModel.user.profileImage ?? Data()) ?? UIImage(systemName: "person.circle.fill")!)
                    .resizable().scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 2))
                    .padding(8)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(viewModel.user.name.split(separator: " ").first ?? "") Lv. \(viewModel.user.level)")
                        .font(.headline).bold()
                        .foregroundStyle(.primary)
                    
                    ProgressView(value: viewModel.user.experience, total: 1000) {
                        
                    } currentValueLabel: {
                        Text("\(Int(viewModel.user.experience))/1000")
                    }
                    .tint(.accentColor)
                }
                .padding(.trailing)
            }
            .background(.thinMaterial, in: .rect(cornerRadius: 40))
            .padding(.horizontal)
        }
        .buttonStyle(.plain)
    }
    
    private var calendarToolbar: some View {
        LabeledContent{
            if viewModel.uniqueTaskDates.isEmpty {
                Text("-")
                    .tag(Date())
            }
            
            Picker("Select Date", selection: $viewModel.selectedDate) {
                ForEach(viewModel.uniqueTaskDates, id: \.self) { date in
                    Text(Calendar.current.isDateInToday(date) ? "Today" : date.formatted(date: .abbreviated, time: .omitted))
                        .tag(date)
                }
            }
            .pickerStyle(.menu)
        } label: {
            Image(systemName: "calendar")
        }
        .padding()
    }
    
    private var addTaskToolbar: some View {
        Button("Add Task", systemImage: "plus") {
            let newTask = viewModel.addTask()
            path.append(newTask)
        }
    }
}

// ... TaskRowView remains the same ...
struct TaskRowView: View {
    @ObservedObject var viewModel: ContentViewModel
    let task: TaskModel
    
    var isTimerActive: Bool {
        task.persistentModelID == viewModel.activeTimerTaskID
    }
    
    var body: some View {
        NavigationLink(value: task) {
            HStack {
                Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.completed ? .green : .orange)
                    .onTapGesture {
                        // Allow tapping the checkmark to complete the task
                        viewModel.toggleCompletion(for: task)
                    }
                
                VStack(alignment: .leading) {
                    Text(task.title).font(.headline)
                    if !task.detailes.isEmpty {
                        Text(task.detailes).font(.caption).foregroundStyle(.secondary)
                    }
                }
                
                Spacer()
                
                if isTimerActive {
                    Text(viewModel.timeRemainingString)
                        .font(.system(.body, design: .monospaced).weight(.medium))
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.blue.opacity(0.1), in: .capsule)
                }
            }
        }
        .onChange(of: viewModel.todoTasks, { _, _ in
            viewModel.fetchAllTasks()
        })
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                viewModel.toggleCompletion(for: task)
            } label: {
                Label(task.completed ? "" : "", systemImage: task.completed ? "xmark" : "checkmark")
            }
            .tint(task.completed ? .orange : .green)
            
            if !task.completed && task.time > 0 {
                Button {
                    viewModel.startTimer(for: task)
                } label: {
                    Label("", systemImage: "timer")
                }
                .tint(.blue)
            }
        }
    }
}
