//
//  EditUserView 2.swift
//  Leveling
//
//  Created by Afonso Rekbaim on 29/07/25.
//


//
//  EditUserView.swift
//  SoloLeveling
//
//  Created by Afonso Rekbaim on 29/07/25.
//

import SwiftUI
import SwiftData

struct EditTaskView: View {
    @Bindable var task: TaskModel
    
    @State private var hours = 0
    @State private var minutes = 0
    
    var secconds: Int {
        (self.hours*3600) + (self.minutes*60)
    }
    
    var body: some View {
        Form {
            Section("Title"){
                TextField("Task's title", text: $task.title)
                    .bold()
                    .labelsVisibility(.visible)
            }
            
            Section("Description"){
                TextField("What is your task about", text: $task.detailes)
            }
            
            Section("Date"){
                DatePicker("Date", selection: $task.date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            
            Section("Task's Duration"){
                HStack{
                    Picker("", selection: $hours) {
                        ForEach(0..<11) { hours in
                            Text(String(format: "%02d", hours))
                        }
                    }
                    .pickerStyle(.wheel)
                    
                    Text("Hours")
                    
                    Text(":")
                    
                    Picker("", selection: $minutes) {
                        ForEach(0..<60) { minutes in
                            Text(String(format: "%02d", minutes))
                        }
                    }
                    .pickerStyle(.wheel)
                    
                    Text("Minutes")
                }
                .frame(height: 50)
            }
            .onChange(of: secconds) { _, newValue in
                task.time = newValue
            }
        }
        .onAppear{
            if task.time != 0{
                if task.time%3600 == 0{
                    hours = task.time/3600
                } else if task.time > 3600{
                    let mod = task.time%3600
                    hours = task.time/3600
                    minutes = mod/60
                } else {
                    minutes = task.time/60
                }
            }
        }
        .navigationTitle("Edit task")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    do {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: TaskModel.self, configurations: config)
        let example = TaskModel()
        return EditTaskView(task: example).modelContainer(container)
    } catch {
        fatalError("Fail to create container")
    }
}
